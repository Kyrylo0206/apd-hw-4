import UIKit

final class DiscoveryViewController: UIViewController {
    private let viewModel: DiscoveryViewModel

    private var breedButtons: [BreedFilter: UIButton] = [:]
    private let selectionLabel = UILabel()

    private let imageView = UIImageView()
    private let nameLabel = UILabel()
    private let breedLabel = UILabel()
    private let cardStack = UIStackView()

    private let errorLabel = UILabel()
    private let retryButton = UIButton(type: .system)
    private let errorStack = UIStackView()

    private let displayContainer = UIView()
    private let favoriteButton = UIButton(type: .system)
    private let nextButton = UIButton(type: .system)
    private let contentStack = UIStackView()

    private let shield = LoadingShieldView()
    private let spinner = UIActivityIndicatorView(style: .large)

    init(viewModel: DiscoveryViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let breedRow = makeBreedRow()
        configureSelectionLabel()
        configureCard()
        configureErrorArea()
        configureActions()
        layoutContent(breedRow: breedRow)
        addOverlays()
        viewModel.onChange = { [weak self] in self?.render() }
        render()
        viewModel.start()
    }

    private func makeBreedRow() -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.distribution = .fillEqually
        row.spacing = 8
        for filter in BreedFilter.allCases {
            let button = UIButton(type: .system)
            button.accessibilityIdentifier = AccessibilityID.breed(filter)
            button.addAction(UIAction { [weak self] _ in self?.viewModel.select(filter) }, for: .touchUpInside)
            breedButtons[filter] = button
            row.addArrangedSubview(button)
        }
        return row
    }

    private func configureSelectionLabel() {
        selectionLabel.font = .preferredFont(forTextStyle: .subheadline)
        selectionLabel.adjustsFontForContentSizeCategory = true
        selectionLabel.textColor = .secondaryLabel
        selectionLabel.textAlignment = .center
        selectionLabel.accessibilityIdentifier = AccessibilityID.breedSelection
    }

    private func configureCard() {
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .systemOrange
        imageView.isAccessibilityElement = true
        imageView.accessibilityTraits = .image
        imageView.accessibilityIdentifier = AccessibilityID.catImage
        imageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            imageView.widthAnchor.constraint(equalToConstant: 160),
            imageView.heightAnchor.constraint(equalToConstant: 160)
        ])

        nameLabel.font = .preferredFont(forTextStyle: .title1)
        nameLabel.adjustsFontForContentSizeCategory = true
        nameLabel.textAlignment = .center
        nameLabel.accessibilityIdentifier = AccessibilityID.catName

        breedLabel.font = .preferredFont(forTextStyle: .body)
        breedLabel.adjustsFontForContentSizeCategory = true
        breedLabel.textColor = .secondaryLabel
        breedLabel.textAlignment = .center

        cardStack.axis = .vertical
        cardStack.alignment = .center
        cardStack.spacing = 8
        cardStack.addArrangedSubview(imageView)
        cardStack.addArrangedSubview(nameLabel)
        cardStack.addArrangedSubview(breedLabel)
        cardStack.translatesAutoresizingMaskIntoConstraints = false
    }

    private func configureErrorArea() {
        errorLabel.text = "Couldn't fetch a cat. Please try again."
        errorLabel.font = .preferredFont(forTextStyle: .body)
        errorLabel.adjustsFontForContentSizeCategory = true
        errorLabel.numberOfLines = 0
        errorLabel.textAlignment = .center
        errorLabel.accessibilityIdentifier = AccessibilityID.catError

        var retryConfiguration = UIButton.Configuration.filled()
        retryConfiguration.title = "Try again"
        retryButton.configuration = retryConfiguration
        retryButton.accessibilityIdentifier = AccessibilityID.catRetry
        retryButton.addAction(UIAction { [weak self] _ in self?.viewModel.retry() }, for: .touchUpInside)

        errorStack.axis = .vertical
        errorStack.alignment = .center
        errorStack.spacing = 16
        errorStack.addArrangedSubview(errorLabel)
        errorStack.addArrangedSubview(retryButton)
        errorStack.translatesAutoresizingMaskIntoConstraints = false
    }

    private func configureActions() {
        var favoriteConfiguration = UIButton.Configuration.filled()
        favoriteConfiguration.title = "Favorite"
        favoriteButton.configuration = favoriteConfiguration
        favoriteButton.accessibilityIdentifier = AccessibilityID.catFavorite
        favoriteButton.addAction(UIAction { [weak self] _ in self?.viewModel.favoriteCurrentCat() }, for: .touchUpInside)

        var nextConfiguration = UIButton.Configuration.bordered()
        nextConfiguration.title = "Next"
        nextButton.configuration = nextConfiguration
        nextButton.accessibilityIdentifier = AccessibilityID.catNext
        nextButton.addAction(UIAction { [weak self] _ in self?.viewModel.next() }, for: .touchUpInside)
    }

    private func layoutContent(breedRow: UIStackView) {
        let actionsRow = UIStackView(arrangedSubviews: [favoriteButton, nextButton])
        actionsRow.axis = .horizontal
        actionsRow.distribution = .fillEqually
        actionsRow.spacing = 12

        displayContainer.addSubview(cardStack)
        displayContainer.addSubview(errorStack)
        NSLayoutConstraint.activate([
            displayContainer.heightAnchor.constraint(equalToConstant: 260),
            cardStack.centerXAnchor.constraint(equalTo: displayContainer.centerXAnchor),
            cardStack.centerYAnchor.constraint(equalTo: displayContainer.centerYAnchor),
            cardStack.leadingAnchor.constraint(greaterThanOrEqualTo: displayContainer.leadingAnchor),
            cardStack.trailingAnchor.constraint(lessThanOrEqualTo: displayContainer.trailingAnchor),
            errorStack.centerXAnchor.constraint(equalTo: displayContainer.centerXAnchor),
            errorStack.centerYAnchor.constraint(equalTo: displayContainer.centerYAnchor),
            errorStack.leadingAnchor.constraint(greaterThanOrEqualTo: displayContainer.leadingAnchor),
            errorStack.trailingAnchor.constraint(lessThanOrEqualTo: displayContainer.trailingAnchor)
        ])

        contentStack.axis = .vertical
        contentStack.spacing = 20
        contentStack.addArrangedSubview(displayContainer)
        contentStack.addArrangedSubview(actionsRow)

        for subview in [breedRow, selectionLabel, contentStack] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            breedRow.topAnchor.constraint(equalTo: guide.topAnchor, constant: 16),
            breedRow.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 20),
            breedRow.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -20),
            selectionLabel.topAnchor.constraint(equalTo: breedRow.bottomAnchor, constant: 12),
            selectionLabel.centerXAnchor.constraint(equalTo: guide.centerXAnchor),
            contentStack.topAnchor.constraint(equalTo: selectionLabel.bottomAnchor, constant: 24),
            contentStack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -20)
        ])
    }

    // Z-order is part of the contract here. The shield must be added after contentStack so it is a
    // sibling above the buttons it has to cover, and pinned to contentStack's edges only so it can
    // never reach the tab bar or the breed row. The spinner must be added after the shield: added
    // before it, the shield would cover the indicator and hide `cat.loading` from the accessibility
    // tree. Reordering these three addSubview calls silently breaks loading-state hittability.
    // Summary: The shield sits above the content and the spinner above the shield, in that order.
    private func addOverlays() {
        shield.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(shield)

        spinner.hidesWhenStopped = true
        spinner.isAccessibilityElement = true
        spinner.accessibilityIdentifier = AccessibilityID.catLoading
        spinner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(spinner)

        NSLayoutConstraint.activate([
            shield.topAnchor.constraint(equalTo: contentStack.topAnchor),
            shield.bottomAnchor.constraint(equalTo: contentStack.bottomAnchor),
            shield.leadingAnchor.constraint(equalTo: contentStack.leadingAnchor),
            shield.trailingAnchor.constraint(equalTo: contentStack.trailingAnchor),
            spinner.centerXAnchor.constraint(equalTo: displayContainer.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: displayContainer.centerYAnchor)
        ])
    }

    // Single place that turns the view model state into UI. The loading branch (also used for the
    // initial idle state) animates the spinner, raises the shield and disables every action, so
    // next, favorite and retry cannot start a second request; breed buttons and navigation are
    // not part of that and stay live. Hidden views leave the accessibility tree, which is what
    // makes cat.image and cat.name disappear while a request is pending.
    // Summary: Rendering is a pure function of the state; loading shields actions but not navigation.
    private func render() {
        renderBreedControls()
        switch viewModel.state {
        case .idle, .loading:
            spinner.startAnimating()
            shield.isHidden = false
            cardStack.isHidden = true
            errorStack.isHidden = true
            retryButton.isEnabled = false
            nextButton.isEnabled = false
            favoriteButton.isEnabled = false
        case .loaded(let cat):
            spinner.stopAnimating()
            shield.isHidden = true
            errorStack.isHidden = true
            cardStack.isHidden = false
            imageView.image = UIImage(systemName: cat.imageName)
            imageView.accessibilityLabel = "\(cat.id.capitalized), \(cat.breedName)"
            nameLabel.text = cat.id.capitalized
            nameLabel.accessibilityValue = cat.id
            breedLabel.text = cat.breedName
            nextButton.isEnabled = true
            favoriteButton.isEnabled = true
            favoriteButton.configuration?.title = viewModel.isCurrentCatFavorite ? "Saved" : "Favorite"
        case .failed:
            spinner.stopAnimating()
            shield.isHidden = true
            cardStack.isHidden = true
            errorStack.isHidden = false
            retryButton.isEnabled = true
            nextButton.isEnabled = true
            favoriteButton.isEnabled = false
            favoriteButton.configuration?.title = "Favorite"
        }
    }

    private func renderBreedControls() {
        for (filter, button) in breedButtons {
            let isSelected = filter == viewModel.filter
            var configuration: UIButton.Configuration = isSelected ? .filled() : .tinted()
            configuration.title = filter.title
            button.configuration = configuration
            button.isSelected = isSelected
        }
        selectionLabel.text = "Showing: \(viewModel.filter.title)"
        selectionLabel.accessibilityValue = viewModel.filter.rawValue
    }
}
