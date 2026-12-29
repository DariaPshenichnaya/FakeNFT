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
        presenter.reload()
    }

    @objc private func showSort() {
        let sheet = UIAlertController(title: String(localized: "Сортировка"), message: nil, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: String(localized: "По имени"), style: .default) { [weak self] _ in
            self?.presenter.reload(sortedBy: .name)
        })
        sheet.addAction(UIAlertAction(title: String(localized: "По рейтингу"), style: .default) { [weak self] _ in
            self?.presenter.reload(sortedBy: .rating)
        })
        sheet.addAction(UIAlertAction(title: String(localized: "Закрыть"), style: .cancel))
        sheet.popoverPresentationController?.barButtonItem = navigationItem.rightBarButtonItem
        present(sheet, animated: true)
    }

    func renderRanking() {
        navigationItem.rightBarButtonItem?.isEnabled = !presenter.isLoading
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
        tableView.reloadData()
    }

    func showRankingError() {
        navigationItem.rightBarButtonItem?.isEnabled = true
        let retryButton = UIButton(type: .system)
        let message = RequestConstants.token.isEmpty
            ? String(localized: "Укажите FAKENFT_TOKEN в схеме Xcode")
            : String(localized: "Не удалось загрузить рейтинг. Повторить")
        retryButton.setTitle(message, for: .normal)
        retryButton.frame.size.height = 56
        retryButton.addAction(UIAction { [weak self] _ in self?.presenter.loadNextPage() }, for: .touchUpInside)
        tableView.tableFooterView = retryButton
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
        onSelectUser?(presenter.users[indexPath.row])
    }
}

final class RankingCell: UITableViewCell, ReuseIdentifying {
    private let positionLabel = UILabel()
    private let avatarImageView = UIImageView()
    private let nameLabel = UILabel()
    private let countLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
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
        card.backgroundColor = .secondarySystemBackground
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
        avatarImageView.kf.setImage(with: user.avatar.flatMap(URL.init(string:)), placeholder: UIImage(systemName: "person.circle"))
    }
}
