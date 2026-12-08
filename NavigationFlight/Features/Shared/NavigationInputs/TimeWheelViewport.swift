import UIKit

/// Keep UIKit's fade outside the three-row editor viewport. A 108pt picker
/// would fade the immediately adjacent numbers almost completely to white.
final class TimeWheelViewport: UIView {
    let picker = UIPickerView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        addSubview(picker)
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        let height = max(216, bounds.height)
        picker.frame = CGRect(x: 0, y: (bounds.height - height) / 2, width: bounds.width, height: height)
    }
}
