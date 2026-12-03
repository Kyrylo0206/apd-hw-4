import UIKit

final class FavoritesViewController: UIViewController {
    private let store: CatinderStore
    private let scrollView = UIScrollView()
    private let rowsStack = UIStackView()
    private let emptyLabel = UILabel()

    init(store: CatinderStore) {
        self.store = store
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        emptyLabel.text = "No favorites yet"
        emptyLabel.font = .preferredFont(forTextStyle: .title3)
        emptyLabel.adjustsFontForContentSizeCategory = true
        emptyLabel.textColor = .secondaryLabel
        emptyLabel.textAlignment = .center
        emptyLabel.accessibilityIdentifier = AccessibilityID.favoritesEmpty

        rowsStack.axis = .vertical
        rowsStack.spacing = 4

        for subview in [scrollView, emptyLabel] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        rowsStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(rowsStack)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: guide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: guide.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            rowsStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            rowsStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -16),
            rowsStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 20),
            rowsStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -20),
            emptyLabel.centerXAnchor.constraint(equalTo: guide.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: guide.centerYAnchor)
        ])
        reload()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    private func reload() {
        for row in rowsStack.arrangedSubviews {
            rowsStack.removeArrangedSubview(row)
            row.removeFromSuperview()
        }
        let favorites = store.favorites
        emptyLabel.isHidden = !favorites.isEmpty
        scrollView.isHidden = favorites.isEmpty
        for cat in favorites {
            let row = FavoriteRowView(cat: cat) { [weak self] in
                self?.store.removeFavorite(id: cat.id)
                self?.reload()
            }
            rowsStack.addArrangedSubview(row)
        }
    }
}
