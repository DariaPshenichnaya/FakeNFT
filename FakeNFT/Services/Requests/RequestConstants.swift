import Foundation

enum RequestConstants {
    #if DEBUG
    static let isMock = ProcessInfo.processInfo.arguments.contains("-FakeNFTMock")
    #else
    static let isMock = false
    #endif
    static var needsToken: Bool { !isMock && token.isEmpty }
    static let baseURL = "https://d5dn3j2ouj72b0ejucbl.apigw.yandexcloud.net"
    static let token = ProcessInfo.processInfo.environment["FAKENFT_TOKEN"] ?? ""
}
