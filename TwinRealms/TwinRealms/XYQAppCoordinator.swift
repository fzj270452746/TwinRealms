
import UIKit

final class XYQAppCoordinator {

    let nav: UINavigationController

    init() {
        let splash = XYQSplashViewController()
        nav = UINavigationController(rootViewController: splash)
        nav.setNavigationBarHidden(true, animated: false)
        nav.view.backgroundColor = XYQTheme.backgroundDeep
        splash.coordinator = self
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-xyqJumpMode"), i + 1 < args.count {
            let mode: XYQMode = args[i + 1] == "1" ? .pathStrategy : .linkMatch
            DispatchQueue.main.async {
                let g = XYQGameViewController(mode: mode, level: 1)
                g.coordinator = self
                self.nav.setViewControllers([g], animated: false)
            }
        }
        #endif
    }

    // MARK: Transitions
    func showHome(animated: Bool = true) {
        let home = XYQHomeViewController()
        home.coordinator = self
        nav.setViewControllers([home], animated: animated)
    }

    func showModeSelect() {
        let vc = XYQModeSelectViewController()
        vc.coordinator = self
        nav.pushViewController(vc, animated: true)
    }

    func showLevelMap(mode: XYQMode) {
        let vc = XYQLevelMapViewController(mode: mode)
        vc.coordinator = self
        nav.pushViewController(vc, animated: true)
    }

    func startGame(mode: XYQMode, level: Int) {
        let vc = XYQGameViewController(mode: mode, level: level)
        vc.coordinator = self
        nav.pushViewController(vc, animated: true)
    }

    func showResult(mode: XYQMode, level: Int, won: Bool, stars: Int, score: Int, coins: Int) {
        let vc = XYQResultViewController(mode: mode, level: level, won: won,
                                        stars: stars, score: score, coinsEarned: coins)
        vc.coordinator = self
        vc.modalPresentationStyle = .overFullScreen
        vc.modalTransitionStyle = .crossDissolve
        nav.present(vc, animated: true)
    }

    func showProgress() {
        let vc = XYQProgressViewController()
        vc.coordinator = self
        nav.pushViewController(vc, animated: true)
    }

    func showSettings() {
        let vc = XYQSettingsViewController()
        vc.coordinator = self
        nav.pushViewController(vc, animated: true)
    }

    func showCollection() {
        let vc = XYQCollectionViewController()
        vc.coordinator = self
        nav.pushViewController(vc, animated: true)
    }

    func showTutorial(presented: Bool = false) {
        let vc = XYQTutorialViewController()
        vc.coordinator = self
        if presented {
            vc.modalPresentationStyle = .overFullScreen
            nav.present(vc, animated: true)
        } else {
            nav.pushViewController(vc, animated: true)
        }
    }

    func showShop() {
        let vc = XYQShopViewController()
        vc.coordinator = self
        nav.pushViewController(vc, animated: true)
    }

    // MARK: Helpers
    func pop() { nav.popViewController(animated: true) }
    func popToHome() {
        if let home = nav.viewControllers.first(where: { $0 is XYQHomeViewController }) {
            nav.popToViewController(home, animated: true)
        } else {
            showHome()
        }
    }

    /// After winning a level, advance to the next one in the same mode.
    func advanceLevel(mode: XYQMode, from level: Int) {
        nav.dismiss(animated: false)
        // Replace the current game VC with the next level's game.
        var vcs = nav.viewControllers
        if vcs.last is XYQGameViewController { vcs.removeLast() }
        let next = XYQGameViewController(mode: mode, level: level + 1)
        next.coordinator = self
        vcs.append(next)
        nav.setViewControllers(vcs, animated: true)
    }

    /// Retry the current level.
    func retryLevel(mode: XYQMode, level: Int) {
        nav.dismiss(animated: false)
        var vcs = nav.viewControllers
        if vcs.last is XYQGameViewController { vcs.removeLast() }
        let again = XYQGameViewController(mode: mode, level: level)
        again.coordinator = self
        vcs.append(again)
        nav.setViewControllers(vcs, animated: true)
    }
}
