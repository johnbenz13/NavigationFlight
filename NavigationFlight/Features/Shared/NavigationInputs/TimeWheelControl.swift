import SwiftUI
import UIKit

/// Shared physical picker mechanics. The feature interprets signed steps and owns
/// carry, minimums and validation. Synchronization never emits an input event.
struct TimeWheelControl: UIViewRepresentable {
    enum Presentation: Equatable {
        case cyclic
        case linear
    }

    let selection: Int?
    let presentation: Presentation
    let automationIdentifier: String
    let accessibilityLabel: String
    let onStep: (Int) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> TimeWheelViewport {
        let viewport = TimeWheelViewport()
        let picker = viewport.picker
        picker.dataSource = context.coordinator
        picker.delegate = context.coordinator
        configure(picker)
        context.coordinator.synchronize(picker, selection: selection)
        return viewport
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TimeWheelViewport, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? 110, height: proposal.height ?? 108)
    }

    func updateUIView(_ viewport: TimeWheelViewport, context: Context) {
        let picker = viewport.picker
        let changedPresentation = context.coordinator.parent.presentation != presentation
        context.coordinator.parent = self
        configure(picker)
        if changedPresentation || context.coordinator.selection != selection {
            context.coordinator.synchronize(picker, selection: selection)
        }
    }

    private func configure(_ picker: UIPickerView) {
        picker.accessibilityIdentifier = automationIdentifier
        picker.accessibilityLabel = accessibilityLabel
    }

    static func dismantleUIView(_ viewport: TimeWheelViewport, coordinator: Coordinator) {
        coordinator.detach(from: viewport.picker)
    }

    final class Coordinator: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        var parent: TimeWheelControl
        var selection: Int?
        var isActive = true
        private(set) var selectedRow = 3000
        private var specialRow = 3000
        private var linearStart = 0
        private var rowCount = 6001

        init(_ parent: TimeWheelControl) { self.parent = parent }

        func detach(from picker: UIPickerView) {
            isActive = false
            picker.delegate = nil
            picker.dataSource = nil
        }

        func synchronize(_ picker: UIPickerView, selection: Int?) {
            self.selection = selection
            switch parent.presentation {
            case .cyclic:
                rowCount = 6001
                selectedRow = 3000 + (selection ?? 0) % 60
            case .linear:
                let value = max(0, selection ?? 0)
                // Fixed-size physical window, independent of the elapsed duration.
                linearStart = max(0, value - 120)
                rowCount = min(240, Int.max - linearStart) + 1
                selectedRow = value - linearStart
            }
            specialRow = selectedRow
            picker.reloadAllComponents()
            picker.selectRow(selectedRow, inComponent: 0, animated: false)
        }

        func numberOfComponents(in pickerView: UIPickerView) -> Int { 1 }
        func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int { rowCount }
        func pickerView(_ pickerView: UIPickerView, rowHeightForComponent component: Int) -> CGFloat {
            max(44, UIFont.preferredFont(forTextStyle: .title3).lineHeight + 8)
        }

        func displayedValue(at row: Int) -> Int? {
            guard (0..<rowCount).contains(row) else { return nil }
            if parent.presentation == .linear { return linearStart + row }
            let value = (selection == nil && row > specialRow ? row - 1 : row) % 60
            return row == specialRow ? selection : value
        }

        func pickerView(_ pickerView: UIPickerView, viewForRow row: Int, forComponent component: Int,
                        reusing view: UIView?) -> UIView {
            let label = (view as? UILabel) ?? UILabel()
            let displayed = displayedValue(at: row)
            label.text = displayed.map { String(format: "%02ld", $0) } ?? "Not set"
            label.font = UIFontMetrics(forTextStyle: .title3).scaledFont(for:
                .systemFont(ofSize: row == selectedRow ? 24 : 18, weight: row == selectedRow ? .semibold : .regular))
            label.adjustsFontForContentSizeCategory = true
            label.textAlignment = .center
            label.textColor = .label
            label.accessibilityLabel = displayed.map { "\(parent.accessibilityLabel), \($0) \(parent.accessibilityLabel.split(separator: " ").last ?? "")" }
                ?? "\(parent.accessibilityLabel), Not set"
            return label
        }

        func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
            guard isActive, (0..<rowCount).contains(row) else { return }
            let steps = row - selectedRow
            guard steps != 0 else { return }
            let next: Int
            if parent.presentation == .linear {
                next = linearStart + row
            } else {
                let delta = selection == nil && steps > 0 ? steps - 1 : steps
                next = (((selection ?? 0) % 60 + delta % 60) % 60 + 60) % 60
            }
            // Recenter before emitting; feature feedback can carry the other wheel.
            synchronize(pickerView, selection: next)
            parent.onStep(steps)
        }
    }
}
