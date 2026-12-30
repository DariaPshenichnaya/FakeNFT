import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    private let servicesAssembly: ServicesAssembly = {
        #if DEBUG
        if RequestConstants.isMock {
            return ServicesAssembly(networkClient: MockNetworkClient(), nftStorage: NftStorageImpl())
        }
        #endif
        return ServicesAssembly(networkClient: DefaultNetworkClient(), nftStorage: NftStorageImpl())
    }()

    func scene(_: UIScene, willConnectTo _: UISceneSession, options _: UIScene.ConnectionOptions) {
        let tabBarController = window?.rootViewController as? TabBarController
        tabBarController?.servicesAssembly = servicesAssembly
        #if DEBUG
        if RequestConstants.isMock, ProcessInfo.processInfo.arguments.contains("-MockDark") {
            window?.overrideUserInterfaceStyle = .dark
        }
        #endif
    }
}
