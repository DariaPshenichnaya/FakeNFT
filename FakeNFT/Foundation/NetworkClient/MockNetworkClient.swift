#if DEBUG
import Foundation

/// One session per launch. Requests run on the same queue.
final class MockNetworkClient: NetworkClient {
    private let queue = DispatchQueue(label: "FakeNFT.mock", qos: .userInitiated)
    private var failOnce = ProcessInfo.processInfo.arguments.contains("-FakeNFTMockFailOnce")
    private let names = [
        "Alex", "Bill", "Alla", "Mads", "Timothée", "Lea", "Eric", "Joaquin Phoenix",
        "Ryan", "Nora", "Lucas", "Oscar", "Marie", "Val", "Sebastian", "Tilda",
        "Luca", "Mila", "Otto", "Paul", "Sara", "Tom", "Jenny", "Daria", "Ulyana",
        "Zoe", "Frida", "Ada", "Matilda", "Ira"
    ]
    private let counts = [112, 98, 72, 71, 51, 23, 11, 5]

    @discardableResult
    func send(request: NetworkRequest, completionQueue: DispatchQueue,
              onResponse: @escaping (Result<Data, Error>) -> Void) -> NetworkTask? {
        queue.asyncAfter(deadline: .now() + 0.25) {
            let result = Result { try JSONSerialization.data(withJSONObject: self.response(for: request)) }
            completionQueue.async { onResponse(result) }
        }
        return nil
    }

    func send<T: Decodable>(request: NetworkRequest, type: T.Type, completionQueue: DispatchQueue,
                            onResponse: @escaping (Result<T, Error>) -> Void) -> NetworkTask? {
        send(request: request, completionQueue: completionQueue) { result in
            onResponse(result.flatMap { data in Result { try JSONDecoder().decode(type, from: data) } })
        }
    }

    private func response(for request: NetworkRequest) throws -> Any {
        guard let url = request.endpoint else { throw URLError(.badURL) }
        switch url.path {
        case "/api/v1/users":
            if failOnce {
                failOnce = false
                throw URLError(.notConnectedToInternet)
            }
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            func value(_ key: String) -> String? { query.first { $0.name == key }?.value }
            let page = max(0, Int(value("page") ?? "") ?? 0)
            let size = max(1, Int(value("size") ?? "") ?? 25)
            var indices = Array(names.indices)
            if value("sortBy") == RankingSort.name.rawValue {
                indices.sort { names[$0].localizedCaseInsensitiveCompare(names[$1]) == .orderedAscending }
            }
            return try indices.dropFirst(page * size).prefix(size).map(user)
        default:
            throw URLError(.unsupportedURL)
        }
    }

    private func user(_ index: Int) throws -> [String: Any] {
        let count = index < counts.count ? counts[index] : index % 5
        let avatar = index == 7 || index < 3 ? 0 : (index - 3) % 4 + 1
        let description = "Дизайнер из Казани, люблю цифровое искусство и бейглы. В моей коллекции уже \(count) NFT, и ещё больше — на моём сайте. Открыт к коллаборациям."
        return [
            "id": String(index), "name": names[index], "rating": names.count - index,
            "avatar": [1, 2].contains(index) ? NSNull() : try asset("avatar\(avatar)." + (avatar == 4 ? "png" : "jpg")) as Any,
            "description": description, "website": "https://portfolio.invalid/\(index)",
            "nfts": (0..<count).map { String($0 + 1) }
        ]
    }

    private func asset(_ name: String) throws -> String {
        guard let url = Bundle.main.url(forResource: name, withExtension: nil, subdirectory: "MockAssets") else {
            throw URLError(.fileDoesNotExist)
        }
        return url.absoluteString
    }
}
#endif
