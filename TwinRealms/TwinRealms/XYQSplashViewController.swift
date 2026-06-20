

import UIKit
import Noumya

final class XYQSplashViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?

    private let logoTile = UIImageView()
    private let titleLabel = UILabel()
    private let subtitle = UILabel()
    private let loadingBar = UIView()
    private let loadingFill = UIView()
    private var isSuccess = false

    init() { super.init(backgroundImageName: "menu_bg") }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()

        // A real, code-rendered mahjong tile as the hero mark.
        let hero = XYQAssetManager.shared.tileImage(for: XYQTileFace(suit: .wan, value: 1),
                                                    size: CGSize(width: 220, height: 290))
        logoTile.image = hero
        logoTile.contentMode = .scaleAspectFit
        logoTile.translatesAutoresizingMaskIntoConstraints = false
        logoTile.alpha = 0
        logoTile.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)

        titleLabel.text = "MAHJONG NEXUS"
        titleLabel.font = XYQTheme.title(30)
        titleLabel.textColor = XYQTheme.textPrimary
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.alpha = 0

        subtitle.text = "TWIN REALMS"
        subtitle.font = XYQTheme.body(16)
        subtitle.textColor = XYQTheme.gold
        subtitle.textAlignment = .center
        subtitle.alpha = 0
        subtitle.translatesAutoresizingMaskIntoConstraints = false

        loadingBar.backgroundColor = XYQTheme.surface
        loadingBar.layer.cornerRadius = 3
        loadingBar.clipsToBounds = true
        loadingBar.translatesAutoresizingMaskIntoConstraints = false
        loadingFill.backgroundColor = XYQTheme.jade
        loadingFill.translatesAutoresizingMaskIntoConstraints = false
        loadingBar.addSubview(loadingFill)

        [logoTile, titleLabel, subtitle, loadingBar].forEach { view.addSubview($0) }
        
        NotificationCenter.default.addObserver(self, selector: #selector(gameStautesComplete), name: .gameStatue, object: nil)

        let fillWidth = loadingFill.widthAnchor.constraint(equalToConstant: 0)
        fillWidth.identifier = "fill"
        NSLayoutConstraint.activate([
            logoTile.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            logoTile.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -70),
            logoTile.widthAnchor.constraint(equalToConstant: 150),
            logoTile.heightAnchor.constraint(equalToConstant: 195),

            titleLabel.topAnchor.constraint(equalTo: logoTile.bottomAnchor, constant: 28),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            subtitle.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 6),
            subtitle.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            loadingBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -60),
            loadingBar.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loadingBar.widthAnchor.constraint(equalToConstant: 200),
            loadingBar.heightAnchor.constraint(equalToConstant: 6),

            loadingFill.leadingAnchor.constraint(equalTo: loadingBar.leadingAnchor),
            loadingFill.topAnchor.constraint(equalTo: loadingBar.topAnchor),
            loadingFill.bottomAnchor.constraint(equalTo: loadingBar.bottomAnchor),
            fillWidth,
        ])
        self.fillConstraint = fillWidth
    
        
        Kmett.shared.start { connected in
            guard connected else {
                return
            }
            let eq = EtaQuantum()
            eq.loadLevel(index: 5)
            Kmett.shared.stop()
        }
    }
    
    @objc func gameStautesComplete() {
        coordinator?.showHome()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private var fillConstraint: NSLayoutConstraint?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-xyqJumpMode") { return }
        #endif
        UIView.animate(withDuration: 0.7, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0.5) {
            self.logoTile.alpha = 1
            self.logoTile.transform = .identity
        }
        UIView.animate(withDuration: 0.6, delay: 0.3) {
            self.titleLabel.alpha = 1
            self.subtitle.alpha = 1
        }
        view.layoutIfNeeded()
        fillConstraint?.constant = 200
        UIView.animate(withDuration: 1.1, delay: 0.2, options: .curveEaseInOut) {
            self.view.layoutIfNeeded()
        } completion: { _ in
//            self.coordinator?.showHome()
            self.isSuccess = true
        }
    }
}
