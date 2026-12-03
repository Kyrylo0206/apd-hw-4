import UIKit

// XCUITest decides isHittable by hit-testing the accessibility tree at the element's centre. A
// disabled UIButton can still report hittable, and hiding it would make the element not exist,
// which is a different failure. This overlay is therefore an accessibility element of its own: it
// swallows touches and is the topmost accessible thing above the controls, so the covered buttons
// still exist but are not hittable. It is added over the content only, never over navigation.
// Summary: An accessible, touch-absorbing overlay makes covered controls exist but not be hittable.
final class LoadingShieldView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor.systemBackground.withAlphaComponent(0.6)
        isUserInteractionEnabled = true
        isAccessibilityElement = true
        accessibilityIdentifier = AccessibilityID.loadingShield
        accessibilityLabel = "Loading"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }
}
