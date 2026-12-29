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
    private(set) var isLoading = false
    private(set) var users: [RankedUser] = []
    private(set) var sort: RankingSort

    init(service: RankingService, defaults: UserDefaults = .standard) {
        self.service = service
        self.defaults = defaults
        sort = defaults.string(forKey: sortKey).flatMap(RankingSort.init(rawValue:)) ?? .rating
    }

    func reload(sortedBy newSort: RankingSort? = nil) {
        guard !isLoading else { return }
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
        isLoading = true
        view?.renderRanking()
        service.users(page: page, size: pageSize, sort: sort) { [weak self] result in
            guard let self else { return }
            isLoading = false
            switch result {
            case .success(let batch):
                var ids = Set(users.map(\.id))
                let additions = batch.filter { ids.insert($0.id).inserted }
                users.append(contentsOf: additions)
                hasMore = batch.count == pageSize && !additions.isEmpty
                page += 1
                view?.renderRanking()
            case .failure:
                view?.showRankingError()
            }
        }
    }
}
