import Foundation
import Observation

@MainActor
@Observable
final class CockpitChartSelectionController {
    struct Loaded {
        let record: CockpitChartSelectionRecord?
        let error: String?
    }

    struct Draft: Identifiable {
        let id: UUID
        let planID: UUID
        var revision: UUID?
        var charts: [CockpitChartReference]
        var isLoading = true
        var isSaving = false
        var canSave = false
        var hasLoadedSelection = false
        var error: String?
    }

    var catalog: ChartCatalog?
    var retryCatalog: (() -> Void)?
    private(set) var plans: [UUID: Loaded] = [:]
    private(set) var draft: Draft?
    private(set) var completedDraftID: UUID?
    private let store: any CockpitChartSelectionStore
    private var writes: [UUID: Task<Void, Never>] = [:]
    private var loadRequests: [UUID: UUID] = [:]

    init(store: any CockpitChartSelectionStore) { self.store = store }

    func load(planID: UUID, force: Bool = false) async {
        if !force, plans[planID] != nil { return }
        await writes[planID]?.value
        let request = UUID()
        loadRequests[planID] = request
        do {
            let record = try await store.load(planID: planID)
            guard !Task.isCancelled, loadRequests[planID] == request else { return }
            plans[planID] = Loaded(record: record, error: nil)
        } catch is CancellationError { return }
        catch {
            guard !Task.isCancelled, loadRequests[planID] == request else { return }
            plans[planID] = Loaded(record: plans[planID]?.record, error: "Saved chart selection unavailable. Existing data is preserved. Retry to reload it.")
        }
    }

    func begin(planID: UUID) -> UUID {
        let id = UUID()
        draft = Draft(id: id, planID: planID, revision: nil, charts: [])
        return id
    }

    func prepareDraft(_ id: UUID) async {
        guard let captured = draft, captured.id == id else { return }
        await load(planID: captured.planID, force: true)
        guard !Task.isCancelled, draft?.id == id else { return }
        let loaded = plans[captured.planID]
        draft?.revision = loaded?.record?.revision
        draft?.charts = CockpitChartReference.unique(loaded?.record?.charts ?? [])
        draft?.error = loaded?.error
        draft?.isLoading = false
        draft?.canSave = loaded != nil && loaded?.error == nil
        draft?.hasLoadedSelection = loaded != nil && loaded?.error == nil
    }

    func toggle(_ reference: CockpitChartReference, draftID: UUID) {
        guard draft?.id == draftID, draft?.isSaving == false, draft?.isLoading == false else { return }
        if draft?.charts.contains(where: { $0.id == reference.id }) == true {
            draft?.charts.removeAll { $0.id == reference.id }
        } else { draft?.charts.append(reference) }
    }

    func clear(draftID: UUID) {
        guard draft?.id == draftID, draft?.isSaving == false else { return }
        draft?.charts = []
    }

    func cancel(_ id: UUID) {
        guard draft?.id == id else { return }
        draft = nil
    }

    /// Retry refreshes the revision without replacing the pilot's unsaved choices.
    func retry(_ id: UUID) async {
        guard let captured = draft, captured.id == id, !captured.isSaving else { return }
        draft?.isLoading = true
        await load(planID: captured.planID, force: true)
        guard !Task.isCancelled, draft?.id == id else { return }
        if !captured.hasLoadedSelection, plans[captured.planID]?.error == nil {
            draft?.charts = CockpitChartReference.unique(plans[captured.planID]?.record?.charts ?? [])
            draft?.hasLoadedSelection = plans[captured.planID] != nil
        }
        draft?.revision = plans[captured.planID]?.record?.revision
        draft?.error = plans[captured.planID]?.error
        draft?.canSave = plans[captured.planID] != nil && plans[captured.planID]?.error == nil
        draft?.isLoading = false
    }

    func save(_ id: UUID) {
        guard let captured = draft, captured.id == id, captured.canSave,
              !captured.isSaving, !captured.isLoading, catalog != nil,
              writes[captured.planID] == nil else { return }
        draft?.isSaving = true
        draft?.error = nil
        // Accepted writes belong to the controller, so dismissing a chooser cannot
        // cancel a durable commit or route a late completion into another draft.
        writes[captured.planID] = Task { [self] in
            loadRequests[captured.planID] = nil
            do {
                let record = try await store.save(planID: captured.planID, charts: captured.charts, expectedRevision: captured.revision)
                plans[captured.planID] = Loaded(record: record, error: nil)
                if draft?.id == id {
                    draft = nil
                    completedDraftID = id
                }
            } catch is CancellationError {
                if draft?.id == id { draft?.isSaving = false }
            } catch {
                if draft?.id == id {
                    draft?.isSaving = false
                    draft?.canSave = false
                    draft?.error = "Your choices are kept here. Retry to reload the saved revision, then Save; the cockpit keeps its previous selection until saving succeeds."
                }
            }
            writes[captured.planID] = nil
        }
    }

    func waitForWrites() async {
        for task in writes.values { await task.value }
    }
}
