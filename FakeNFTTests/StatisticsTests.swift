import XCTest
@testable import FakeNFT

final class RankingTests: XCTestCase {
    private final class Service: RankingService {
        var requests: [Int] = []
        var completion: ((Result<[RankedUser], Error>) -> Void)?
        func users(page: Int, size: Int, sort: RankingSort, completion: @escaping (Result<[RankedUser], Error>) -> Void) {
            requests.append(page)
            self.completion = completion
        }
    }

    @MainActor
    func testRankingInteractionDuringLoadingAndRetry() throws {
        let service = Service()
        let presenter = RankingPresenter(service: service)
        let rankingViewController = RankingViewController(presenter: presenter)
        rankingViewController.loadViewIfNeeded()
        let sortButton = try XCTUnwrap(rankingViewController.navigationItem.rightBarButtonItem)
        let rankingTableView = try XCTUnwrap(rankingViewController.tableView)

        presenter.loadNextPage()
        XCTAssertFalse(sortButton.isEnabled)
        XCTAssertFalse(rankingTableView.isUserInteractionEnabled)
        service.completion?(.failure(NetworkClientError.parsingError))
        XCTAssertTrue(sortButton.isEnabled)
        XCTAssertTrue(rankingTableView.isUserInteractionEnabled)

        let retryButton = try XCTUnwrap(rankingTableView.tableFooterView as? UIButton)
        retryButton.sendActions(for: .touchUpInside)
        XCTAssertFalse(sortButton.isEnabled)
        XCTAssertFalse(rankingTableView.isUserInteractionEnabled)
        service.completion?(.success([]))
        XCTAssertTrue(sortButton.isEnabled)
        XCTAssertTrue(rankingTableView.isUserInteractionEnabled)
    }

    @MainActor
    func testPendingRequestDoesNotRetainRankingScreen() {
        let service = Service()
        weak var releasedViewController: RankingViewController?
        weak var releasedPresenter: RankingPresenter?
        autoreleasepool {
            let presenter = RankingPresenter(service: service)
            let rankingViewController = RankingViewController(presenter: presenter)
            rankingViewController.loadViewIfNeeded()
            presenter.loadNextPage()
            releasedViewController = rankingViewController
            releasedPresenter = presenter
        }
        XCTAssertNotNil(service.completion)
        XCTAssertNil(releasedViewController)
        XCTAssertNil(releasedPresenter)
        service.completion?(.success([]))
    }

    func testPaginationIgnoresDuplicateRequestsAndRetriesFailedPage() throws {
        let service = Service()
        let presenter = RankingPresenter(service: service)
        presenter.loadNextPage()
        presenter.loadNextPage()
        service.completion?(.failure(NetworkClientError.parsingError))
        presenter.loadNextPage()
        let users = try (0..<25).map { index in
            let json = #"{"id":"\#(index)","name":"Alex","nfts":[],"rating":10}"#
            return try JSONDecoder().decode(RankedUser.self, from: Data(json.utf8))
        }
        service.completion?(.success(users))
        presenter.loadNextPage()
        service.completion?(.success(users))
        presenter.loadNextPage()
        XCTAssertEqual(service.requests, [0, 0, 1])
        XCTAssertEqual(presenter.users.count, 25)
    }

    func testShortPageDoesNotEndRankingAndNamesRemainSorted() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let service = Service()
        let presenter = RankingPresenter(service: service, defaults: defaults)
        let users = try ["Zoe", "Ada", "Bill"].map { name in
            let json = #"{"id":"\#(name)","name":"\#(name)","nfts":[],"rating":"4"}"#
            return try JSONDecoder().decode(RankedUser.self, from: Data(json.utf8))
        }
        presenter.reload(sortedBy: .name)
        service.completion?(.success(Array(users.prefix(2))))
        presenter.loadNextPage()
        service.completion?(.success(Array(users.suffix(2))))
        presenter.loadNextPage()
        service.completion?(.success([]))
        presenter.loadNextPage()
        XCTAssertEqual(service.requests, [0, 1, 2])
        XCTAssertEqual(presenter.users.map(\.name), ["Ada", "Bill", "Zoe"])
    }

    func testSortingWhileLoadingIgnoresEarlierResponse() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let service = Service()
        let presenter = RankingPresenter(service: service, defaults: defaults)
        presenter.reload()
        let initialResponse = try XCTUnwrap(service.completion)
        presenter.reload(sortedBy: .name)
        initialResponse(.success([]))
        XCTAssertTrue(presenter.isLoading)
        XCTAssertEqual(presenter.sort, .name)
        XCTAssertEqual(service.requests, [0, 0])
        service.completion?(.success([]))
        XCTAssertFalse(presenter.isLoading)
    }

    func testSortPersistsAndResetsPage() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let service = Service()
        let presenter = RankingPresenter(service: service, defaults: defaults)
        XCTAssertEqual(presenter.sort, .rating)
        presenter.reload()
        service.completion?(.success([]))
        presenter.reload(sortedBy: .name)
        XCTAssertEqual(service.requests, [0, 0])
        XCTAssertEqual(RankingPresenter(service: service, defaults: defaults).sort, .name)
    }
}
