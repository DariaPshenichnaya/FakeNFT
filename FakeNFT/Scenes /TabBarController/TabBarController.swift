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

        let rankingPresenter = RankingPresenter(service: servicesAssembly.statisticsService)
        let rankingViewController = RankingViewController(presenter: rankingPresenter)
        let statisticsNavigationController = UINavigationController(rootViewController: rankingViewController)
        statisticsNavigationController.navigationBar.tintColor = .label
        statisticsNavigationController.tabBarItem = UITabBarItem(
            title: String(localized: "Статистика"), image: UIImage(systemName: "flag.2.crossed.fill"), tag: 3
        )
        viewControllers = [catalogController, statisticsNavigationController]

        view.backgroundColor = .systemBackground
    }
}
