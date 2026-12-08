import Testing
import UIKit
@testable import NavigationFlight

struct NavigationInputTests {
    @MainActor
    @Test func rejectedWheelStepRestoresAuthoritativeSelectionWithoutExtraInput() {
        var events: [Int] = []
        let control = wheel(selection: 30, presentation: .cyclic) { events.append($0) }
        let coordinator = control.makeCoordinator()
        let picker = UIPickerView()
        picker.dataSource = coordinator
        picker.delegate = coordinator
        coordinator.synchronize(picker, selection: 30)
        let acceptedRow = coordinator.selectedRow
        for _ in 0..<2 {
            picker.selectRow(acceptedRow - 1, inComponent: 0, animated: false)
            coordinator.pickerView(picker, didSelectRow: acceptedRow - 1, inComponent: 0)
            #expect(coordinator.selection == 30)
            #expect(picker.selectedRow(inComponent: 0) == acceptedRow)
        }
        #expect(events == [-1, -1])
    }

    @MainActor
    @Test func wheelSynchronizationAndTeardownDoNotEmitInput() {
        var events: [Int] = []
        let control = wheel(selection: 61, presentation: .linear) { events.append($0) }
        let coordinator = control.makeCoordinator()
        let picker = UIPickerView()
        coordinator.synchronize(picker, selection: 61)
        coordinator.synchronize(picker, selection: 62)
        coordinator.pickerView(picker, didSelectRow: coordinator.selectedRow, inComponent: 0)
        #expect(events.isEmpty)
        coordinator.detach(from: picker)
        coordinator.pickerView(picker, didSelectRow: coordinator.selectedRow + 1, inComponent: 0)
        #expect(events.isEmpty)
    }

    @MainActor
    @Test func wheelsPreserveSignedPhysicalStepsAndLinearMinuteNeighbors() {
        var events: [Int] = []
        let control = wheel(selection: 61, presentation: .linear) { events.append($0) }
        let coordinator = control.makeCoordinator()
        let picker = UIPickerView()
        coordinator.synchronize(picker, selection: 61)
        #expect(coordinator.displayedValue(at: coordinator.selectedRow - 1) == 60)
        #expect(coordinator.displayedValue(at: coordinator.selectedRow + 1) == 62)
        coordinator.pickerView(picker, didSelectRow: coordinator.selectedRow + 4, inComponent: 0)
        // The owner supplies accepted values; the control only emits row steps.
        #expect(coordinator.selection == 61)
        coordinator.parent = wheel(selection: 65, presentation: .linear) { events.append($0) }
        coordinator.synchronize(picker, selection: 65)
        coordinator.pickerView(picker, didSelectRow: coordinator.selectedRow - 3, inComponent: 0)
        #expect(events == [4, -3])
        coordinator.parent = wheel(selection: 62, presentation: .linear) { events.append($0) }
        coordinator.synchronize(picker, selection: 62)
        #expect(coordinator.selection == 62)
        coordinator.parent = wheel(selection: 59, presentation: .cyclic) { events.append($0) }
        coordinator.synchronize(picker, selection: 59)
        coordinator.pickerView(picker, didSelectRow: coordinator.selectedRow + 1, inComponent: 0)
        #expect(events == [4, -3, 1])
        #expect(coordinator.selection == 59)
        coordinator.parent = wheel(selection: 0, presentation: .cyclic) { events.append($0) }
        coordinator.synchronize(picker, selection: 0)
        #expect(coordinator.selection == 0)
    }

    @MainActor
    @Test func linearWheelHasBoundedStorageAtIntegerExtremes() {
        let control = wheel(selection: Int.max, presentation: .linear) { _ in }
        let coordinator = control.makeCoordinator()
        let picker = UIPickerView()
        coordinator.synchronize(picker, selection: Int.max)
        #expect(coordinator.pickerView(picker, numberOfRowsInComponent: 0) <= 6001)
        #expect(coordinator.displayedValue(at: coordinator.selectedRow) == Int.max)
        coordinator.synchronize(picker, selection: 0)
        #expect(coordinator.selectedRow == 0)
        #expect(coordinator.displayedValue(at: 1) == 1)
    }

    @MainActor
    @Test func elapsedETAUsesExactSecondsAcrossHourAndRejectsOverflow() {
        let leg = UUID()
        let target = NavigationTimingTargetKey(legID: leg, kind: .destination, targetID: UUID())
        var flight = Flight(flightPlanID: UUID(), legIDs: [leg], activeLegIndex: 0, executionMode: .noWind)
        flight.initializePilotETA(targetKey: target, plannedElapsedSeconds: 3600)
        flight.adjustPilotETA(targetKey: target, by: -1)
        #expect(flight.pilotETAState(targetKey: target)?.draftSeconds == 3599)
        flight.adjustPilotETA(targetKey: target, by: 1)
        #expect(flight.pilotETAState(targetKey: target)?.draftSeconds == 3600)
        flight.adjustPilotETA(targetKey: target, by: 75, currentElapsedSeconds: 3630)
        #expect(flight.pilotETAState(targetKey: target)?.draftSeconds == 3675)
        flight.adjustPilotETA(targetKey: target, by: Int.max)
        #expect(flight.pilotETAState(targetKey: target)?.draftSeconds == 3675)
        flight.adjustPilotETA(targetKey: target, by: -60, currentElapsedSeconds: 3630)
        #expect(flight.pilotETAState(targetKey: target)?.draftSeconds == 3630)
        #expect(flight.commitPilotETA(targetKey: target, currentElapsedSeconds: 3630) == nil)
        #expect(flight.committedPilotETA(targetKey: target) == 3630)
        flight.beginEditingPilotETA(targetKey: target, currentElapsedSeconds: 3630)
        #expect(flight.commitPilotETA(targetKey: target, currentElapsedSeconds: 3631) == .staleDraft(minimumSeconds: 3635))
        #expect(flight.pilotETAState(targetKey: target)?.draftSeconds == 3630)
        flight.cancelPilotETAEditing(targetKey: target)
        flight.adjustPilotETA(targetKey: target, by: 60)
        #expect(flight.committedPilotETA(targetKey: target) == 3630)
        #expect(flight.pilotETAState(targetKey: target)?.draftSeconds == 3630)
    }

    @MainActor
    private func wheel(selection: Int?, presentation: TimeWheelControl.Presentation,
                       onStep: @escaping (Int) -> Void) -> TimeWheelControl {
        TimeWheelControl(selection: selection, presentation: presentation,
                         automationIdentifier: "test-wheel", accessibilityLabel: "ETA minutes", onStep: onStep)
    }
}
