import UIKit

final class TabBarController: UITabBarController {

    var servicesAssembly: ServicesAssembly!

    private let catalogTabBarItem = UITabBarItem(
        title: NSLocalizedString("Tab.catalog", comment: ""),
        image: UIImage(systemName: "square.stack.3d.up.fill"),
        tag: 0
    )

    override func viewDidLoad() {
        super.viewDidLoad()

        let catalogController = TestCatalogViewController(
            servicesAssembly: servicesAssembly
        )
        catalogController.tabBarItem = catalogTabBarItem

        let defaults = RequestConstants.isMock ? UserDefaults(suiteName: "FakeNFT.Mock") : .standard
        let rankingPresenter = RankingPresenter(service: servicesAssembly.statisticsService, defaults: defaults ?? .standard)
        let rankingViewController = RankingViewController(presenter: rankingPresenter)
        let statisticsNavigationController = UINavigationController(rootViewController: rankingViewController)
        statisticsNavigationController.navigationBar.tintColor = .label
        statisticsNavigationController.tabBarItem = UITabBarItem(
            title: String(localized: "Статистика"), image: UIImage(systemName: "flag.2.crossed.fill"), tag: 3
        )
        viewControllers = [catalogController, statisticsNavigationController]
        if RequestConstants.isMock { selectedViewController = statisticsNavigationController }

        view.backgroundColor = .systemBackground
    }
}
