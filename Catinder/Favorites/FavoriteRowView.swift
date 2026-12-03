import UIKit

// The element exposed as favorite.<id> is the name label, not the row. If the row container were an
// accessibility element it would absorb its children and hide the Remove button from XCUITest, which
// needs favorite.remove.<id> as a separate hittable control. The row itself therefore stays a plain
// non-accessible container, and the decorative image is excluded from the accessibility tree.
// Summary: Only the label and the button are accessible so each identifier resolves to one element.
final class FavoriteRowView: UIView {
    init(cat: Cat, onRemove: @escaping () -> Void) {
        super.init(frame: .zero)

        let iconView = UIImageView(image: UIImage(systemName: cat.imageName))
        iconView.tintColor = .systemOrange
        iconView.contentMode = .scaleAspectFit
        iconView.isAccessibilityElement = false
        iconView.setContentHuggingPriority(.required, for: .horizontal)
        iconView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 44),
            iconView.heightAnchor.constraint(equalToConstant: 44)
        ])

        let nameLabel = UILabel()
        nameLabel.text = "\(cat.id.capitalized) · \(cat.breedName)"
        nameLabel.font = .preferredFont(forTextStyle: .headline)
        nameLabel.adjustsFontForContentSizeCategory = true
        nameLabel.numberOfLines = 0
        nameLabel.accessibilityIdentifier = AccessibilityID.favorite(cat.id)
        nameLabel.accessibilityValue = cat.id

        var configuration = UIButton.Configuration.tinted()
        configuration.title = "Remove"
        let removeButton = UIButton(configuration: configuration)
        removeButton.accessibilityIdentifier = AccessibilityID.favoriteRemove(cat.id)
        removeButton.accessibilityLabel = "Remove \(cat.id.capitalized)"
        removeButton.setContentHuggingPriority(.required, for: .horizontal)
        removeButton.addAction(UIAction { _ in onRemove() }, for: .touchUpInside)

        let row = UIStackView(arrangedSubviews: [iconView, nameLabel, removeButton])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }
}
