import Foundation

enum RankingSort: String {
    case rating = "rating,desc"
    case name = "name,asc"
}

protocol RankingView: AnyObject {
    func renderRanking()
    func showRankingError()
}

final class RankingPresenter {
    weak var view: RankingView?
    private let service: RankingService
    private let defaults: UserDefaults
    private let sortKey = "statistics.sort"
    private let pageSize = 25
    private var page = 0
    private var hasMore = true
    private var activeRequest: UUID?
    var isLoading: Bool { activeRequest != nil }
    private(set) var users: [RankedUser] = []
    private(set) var sort: RankingSort

    init(service: RankingService, defaults: UserDefaults = .standard) {
        self.service = service
        self.defaults = defaults
        sort = defaults.string(forKey: sortKey).flatMap(RankingSort.init(rawValue:)) ?? .rating
    }

    func reload(sortedBy newSort: RankingSort? = nil) {
        guard !isLoading || newSort != nil else { return }
        activeRequest = nil
        if let newSort {
            sort = newSort
            defaults.set(sort.rawValue, forKey: sortKey)
        }
        users.removeAll()
        page = 0
        hasMore = true
        loadNextPage()
    }

    func loadNextPage() {
        guard !isLoading, hasMore else { return }
        let requestID = UUID()
        activeRequest = requestID
        view?.renderRanking()
        service.users(page: page, size: pageSize, sort: sort) { [weak self] result in
            guard let self, activeRequest == requestID else { return }
            activeRequest = nil
            switch result {
            case .success(let batch):
                var ids = Set(users.map(\.id))
                let additions = batch.filter { ids.insert($0.id).inserted }
                users.append(contentsOf: additions)
                if sort == .name {
                    users.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
                }
                // FakeNFT can return a short page even when more users follow.
                hasMore = !additions.isEmpty
                page += 1
                view?.renderRanking()
            case .failure:
                view?.showRankingError()
            }
        }
    }
}
