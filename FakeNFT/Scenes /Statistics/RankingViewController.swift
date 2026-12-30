import UIKit
import Kingfisher

final class RankingViewController: UITableViewController, RankingView {
    private let presenter: RankingPresenter
    private let loadingIndicator = UIActivityIndicatorView(style: .medium)
    var onSelectUser: ((RankedUser) -> Void)?

    init(presenter: RankingPresenter) {
        self.presenter = presenter
        super.init(style: .plain)
        presenter.view = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(RankingCell.self)
        tableView.backgroundColor = .statisticsBackground
        tableView.separatorStyle = .none
        tableView.rowHeight = 88
        tableView.contentInset.top = 16
        tableView.accessibilityIdentifier = "statistics.ranking"
        navigationItem.backButtonDisplayMode = .minimal
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "line.3.horizontal.decrease"),
            style: .plain, target: self, action: #selector(showSort)
        )
        navigationItem.rightBarButtonItem?.accessibilityLabel = String(localized: "Сортировка")
        if RequestConstants.needsToken {
            navigationItem.rightBarButtonItem?.isEnabled = false
            let tokenLabel = UILabel()
            tokenLabel.text = String(localized: "Укажите FAKENFT_TOKEN в схеме Xcode")
            tokenLabel.textAlignment = .center
            tokenLabel.numberOfLines = 0
            tokenLabel.frame.size.height = 80
            tableView.tableFooterView = tokenLabel
        } else {
            presenter.reload()
        }
    }

    @objc private func showSort() {
        guard !presenter.isLoading, presentedViewController == nil else { return }
        let sortViewController = RankingSortViewController()
        sortViewController.modalPresentationStyle = .overFullScreen
        sortViewController.modalTransitionStyle = .crossDissolve
        sortViewController.onSelect = { [weak presenter] in presenter?.reload(sortedBy: $0) }
        present(sortViewController, animated: true)
    }

    private func setLoading(_ isLoading: Bool) {
        tableView.isUserInteractionEnabled = !isLoading
        navigationItem.rightBarButtonItem?.isEnabled = !isLoading
        if !isLoading {
            loadingIndicator.stopAnimating()
        }
    }

    func renderRanking() {
        setLoading(presenter.isLoading)
        tableView.tableFooterView = nil
        if presenter.isLoading {
            loadingIndicator.startAnimating()
            loadingIndicator.frame.size.height = 44
            tableView.tableFooterView = loadingIndicator
        } else if presenter.users.isEmpty {
            let emptyLabel = UILabel()
            emptyLabel.textAlignment = .center
            emptyLabel.text = String(localized: "Пользователей пока нет")
            emptyLabel.frame.size.height = 80
            tableView.tableFooterView = emptyLabel
        }
        if !presenter.isLoading || presenter.users.isEmpty {
            tableView.reloadData()
        }
    }

    func showRankingError() {
        setLoading(false)
        let retryButton = UIButton(type: .system)
        retryButton.setTitle(String(localized: "Error.repeat"), for: .normal)
        retryButton.frame.size.height = 56
        retryButton.addAction(UIAction { [weak self] _ in self?.presenter.loadNextPage() }, for: .touchUpInside)
        tableView.tableFooterView = retryButton
        guard view.window != nil, presentedViewController == nil else { return }
        let alert = UIAlertController(title: String(localized: "Error.network"), message: nil, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: String(localized: "Error.repeat"), style: .default) { [weak self] _ in
            self?.presenter.loadNextPage()
        })
        alert.addAction(UIAlertAction(title: String(localized: "Закрыть"), style: .cancel))
        present(alert, animated: true)
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        presenter.users.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell: RankingCell = tableView.dequeueReusableCell()
        cell.configure(user: presenter.users[indexPath.row], position: indexPath.row + 1)
        return cell
    }

    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        guard indexPath.row == presenter.users.count - 1 else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, indexPath.row == presenter.users.count - 1 else { return }
            presenter.loadNextPage()
        }
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard !presenter.isLoading else { return }
        onSelectUser?(presenter.users[indexPath.row])
    }
}

private final class RankingSortViewController: UIViewController {
    var onSelect: ((RankingSort) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        let background = UIControl()
        background.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        background.addAction(UIAction { [weak self] _ in self?.close() }, for: .touchUpInside)
        background.frame = view.bounds
        background.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(background)

        let titleLabel = UILabel()
        titleLabel.text = String(localized: "Сортировка")
        titleLabel.textColor = .secondaryLabel
        titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        titleLabel.textAlignment = .center
        titleLabel.backgroundColor = .secondarySystemGroupedBackground
        titleLabel.heightAnchor.constraint(equalToConstant: 42).isActive = true
        let byNameButton = button(String(localized: "По имени"), sort: .name)
        let byRatingButton = button(String(localized: "По рейтингу"), sort: .rating)
        let actions = UIStackView(arrangedSubviews: [titleLabel, byNameButton, byRatingButton])
        actions.axis = .vertical
        actions.spacing = 1 / traitCollection.displayScale
        actions.backgroundColor = .separator
        actions.layer.cornerRadius = 13
        actions.clipsToBounds = true
        let cancelButton = button(String(localized: "Закрыть"), sort: nil)
        cancelButton.layer.cornerRadius = 13
        let panel = UIStackView(arrangedSubviews: [actions, cancelButton])
        panel.axis = .vertical
        panel.spacing = 8
        panel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panel)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            panel.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 8),
            panel.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -8),
            panel.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -8)
        ])
    }

    private func button(_ title: String, sort: RankingSort?) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 20, weight: sort == nil ? .semibold : .regular)
        button.backgroundColor = .secondarySystemGroupedBackground
        button.heightAnchor.constraint(equalToConstant: 60).isActive = true
        button.addAction(UIAction { [weak self] _ in self?.close(sort) }, for: .touchUpInside)
        return button
    }

    private func close(_ sort: RankingSort? = nil) {
        guard !isBeingDismissed else { return }
        dismiss(animated: true) { [onSelect] in
            if let sort { onSelect?(sort) }
        }
    }

    override func accessibilityPerformEscape() -> Bool {
        close()
        return true
    }
}

final class RankingCell: UITableViewCell, ReuseIdentifying {
    private let positionLabel = UILabel()
    private let avatarImageView = UIImageView()
    private let nameLabel = UILabel()
    private let countLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        positionLabel.textColor = .statisticsText
        nameLabel.textColor = .statisticsText
        countLabel.textColor = .statisticsText
        positionLabel.font = .systemFont(ofSize: 15)
        positionLabel.textAlignment = .center
        positionLabel.adjustsFontSizeToFitWidth = true
        nameLabel.font = .systemFont(ofSize: 22, weight: .bold)
        countLabel.font = nameLabel.font
        countLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        avatarImageView.contentMode = .scaleAspectFill
        avatarImageView.clipsToBounds = true
        avatarImageView.layer.cornerRadius = 14
        let card = UIStackView(arrangedSubviews: [avatarImageView, nameLabel, countLabel])
        card.spacing = 8
        card.alignment = .center
        card.backgroundColor = .statisticsCard
        card.layer.cornerRadius = 12
        card.isLayoutMarginsRelativeArrangement = true
        card.directionalLayoutMargins = .init(top: 0, leading: 16, bottom: 0, trailing: 16)
        let row = UIStackView(arrangedSubviews: [positionLabel, card])
        row.spacing = 8
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        NSLayoutConstraint.activate([
            avatarImageView.widthAnchor.constraint(equalToConstant: 28),
            avatarImageView.heightAnchor.constraint(equalToConstant: 28),
            positionLabel.widthAnchor.constraint(equalToConstant: 27),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func configure(user: RankedUser, position: Int) {
        positionLabel.text = position.formatted()
        nameLabel.text = user.name
        countLabel.text = user.nfts.count.formatted()
        avatarImageView.kf.cancelDownloadTask()
        avatarImageView.tintColor = .secondaryLabel
        avatarImageView.kf.setImage(with: user.avatar.flatMap(URL.init(string:)), placeholder: UIImage(systemName: "person.crop.circle.fill"))
    }
}
