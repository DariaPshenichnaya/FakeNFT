import Foundation

struct RankedUser: Decodable {
    let id: String
    let name: String
    let avatar: String?
    let description: String?
    let website: String?
    let nfts: [String]
    let rating: Int

    private enum CodingKeys: String, CodingKey {
        case id, name, avatar, description, website, nfts, rating
    }

    init(from decoder: Decoder) throws {
        let data = try decoder.container(keyedBy: CodingKeys.self)
        id = try data.decode(String.self, forKey: .id)
        name = try data.decode(String.self, forKey: .name)
        avatar = try data.decodeIfPresent(String.self, forKey: .avatar)
        description = try data.decodeIfPresent(String.self, forKey: .description)
        website = try data.decodeIfPresent(String.self, forKey: .website)
        nfts = try data.decode([String].self, forKey: .nfts)
        // The API schema specifies a string, the example uses a number.
        if let number = try? data.decode(Int.self, forKey: .rating) {
            rating = number
        } else if let number = Int(try data.decode(String.self, forKey: .rating)) {
            rating = number
        } else {
            throw DecodingError.dataCorruptedError(forKey: .rating, in: data, debugDescription: "Invalid rating")
        }
    }
}

struct StatisticsRequest: NetworkRequest {
    let path: String
    var query: [URLQueryItem] = []
    var httpMethod: HttpMethod = .get
    var dto: Dto?

    var endpoint: URL? {
        let url = URL(string: RequestConstants.baseURL)?.appending(path: "api/v1/" + path)
        return query.isEmpty ? url : url?.appending(queryItems: query)
    }
}

protocol RankingService {
    func users(page: Int, size: Int, sort: RankingSort, completion: @escaping (Result<[RankedUser], Error>) -> Void)
}

final class StatisticsService: RankingService {
    private let client: NetworkClient
    private let queue = DispatchQueue(label: "statistics.network", qos: .userInitiated)

    init(client: NetworkClient) {
        self.client = client
    }

    func users(page: Int, size: Int, sort: RankingSort, completion: @escaping (Result<[RankedUser], Error>) -> Void) {
        let request = StatisticsRequest(path: "users", query: [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "size", value: String(size)),
            URLQueryItem(name: "sortBy", value: sort.rawValue)
        ])
        send(request, completion: completion)
    }

    func send<T: Decodable>(_ request: StatisticsRequest, completion: @escaping (Result<T, Error>) -> Void) {
        client.send(request: request, type: T.self, completionQueue: queue) { result in
            DispatchQueue.main.async { completion(result) }
        }
    }
}
