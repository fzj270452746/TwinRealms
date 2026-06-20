//
//  XYQHomeViewController.swift
//  Mahjong Twin Realms
//

import UIKit

final class XYQHomeViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?

    private let coinChip = XYQCoinChip()
    private let titleLabel = UILabel()
    private let starLabel = UILabel()

    init() { super.init(backgroundImageName: "menu_bg") }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        buildHeader()
        buildHeroTiles()
        buildButtons()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        coinChip.setCoins(XYQStore.coins)
        starLabel.text = "★ \(XYQStore.totalStars)"
    }

    private func buildHeader() {
        coinChip.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(coinChip)

        starLabel.font = XYQTheme.mono(15)
        starLabel.textColor = XYQTheme.gold
        starLabel.translatesAutoresizingMaskIntoConstraints = false
        let starBg = XYQPanel()
        starBg.translatesAutoresizingMaskIntoConstraints = false
        starBg.addSubview(starLabel)
        view.addSubview(starBg)

        titleLabel.text = "Mahjong Nexus"
        titleLabel.font = XYQTheme.title(34)
        titleLabel.textColor = XYQTheme.textPrimary
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        let sub = UILabel()
        sub.text = "TWIN REALMS"
        sub.font = XYQTheme.body(15)
        sub.textColor = XYQTheme.gold
        sub.textAlignment = .center
        sub.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLabel); view.addSubview(sub)

        NSLayoutConstraint.activate([
            coinChip.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            coinChip.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            coinChip.heightAnchor.constraint(equalToConstant: 36),

            starBg.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            starBg.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            starBg.heightAnchor.constraint(equalToConstant: 36),
            starLabel.leadingAnchor.constraint(equalTo: starBg.leadingAnchor, constant: 14),
            starLabel.trailingAnchor.constraint(equalTo: starBg.trailingAnchor, constant: -14),
            starLabel.centerYAnchor.constraint(equalTo: starBg.centerYAnchor),

            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 70),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            sub.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            sub.centerXAnchor.constraint(equalTo: view.centerXAnchor),
        ])
    }

    private func buildHeroTiles() {
        // A small fan of three real, code-drawn tiles as a showcase.
        let faces = [XYQTileFace(suit: .bamboo, value: 8),
                     XYQTileFace(suit: .circle, value: 5),
                     XYQTileFace(suit: .wan, value: 3)]
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(container)
        NSLayoutConstraint.activate([
            container.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            container.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -40),
            container.widthAnchor.constraint(equalToConstant: 260),
            container.heightAnchor.constraint(equalToConstant: 200),
        ])
        let angles: [CGFloat] = [-0.18, 0, 0.18]
        let offsets: [CGFloat] = [-78, 0, 78]
        for (i, f) in faces.enumerated() {
            let iv = UIImageView(image: XYQAssetManager.shared.tileImage(for: f, size: CGSize(width: 150, height: 195)))
            iv.contentMode = .scaleAspectFit
            iv.translatesAutoresizingMaskIntoConstraints = false
            iv.layer.shadowColor = UIColor.black.cgColor
            iv.layer.shadowOpacity = 0.4
            iv.layer.shadowRadius = 10
            iv.layer.shadowOffset = CGSize(width: 0, height: 6)
            container.addSubview(iv)
            NSLayoutConstraint.activate([
                iv.centerXAnchor.constraint(equalTo: container.centerXAnchor, constant: offsets[i]),
                iv.centerYAnchor.constraint(equalTo: container.centerYAnchor, constant: i == 1 ? -10 : 6),
                iv.widthAnchor.constraint(equalToConstant: 104),
                iv.heightAnchor.constraint(equalToConstant: 135),
            ])
            iv.transform = CGAffineTransform(rotationAngle: angles[i])
        }
    }

    private func buildButtons() {
        let play = XYQButton(title: "Play", style: .primary)
        let progress = XYQButton(title: "Progress", style: .secondary)
        let collection = XYQButton(title: "Collection", style: .secondary)
        let shop = XYQButton(title: "Shop", style: .gold)

        let row = UIStackView(arrangedSubviews: [progress, collection])
        row.axis = .horizontal; row.distribution = .fillEqually; row.spacing = 12

        let stack = UIStackView(arrangedSubviews: [play, row, shop])
        stack.axis = .vertical; stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        // Settings + tutorial as icon buttons bottom corners.
        let settings = XYQIconButton(system: "gearshape.fill")
        let tutorial = XYQIconButton(system: "questionmark")
        settings.translatesAutoresizingMaskIntoConstraints = false
        tutorial.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(settings); view.addSubview(tutorial)
        
        
//        if let duie = UIStoryboard(name: "LaunchScreen", bundle: nil).instantiateInitialViewController()?.view {
//            duie.frame = self.view.frame
//            duie.tag = 126
//            view.addSubview(duie)
//        }

        let maxW: CGFloat = isPad ? 460 : 9999
        NSLayoutConstraint.activate([
            stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -90),
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -28),
            stack.widthAnchor.constraint(lessThanOrEqualToConstant: maxW),
            stack.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: isPad ? 0.6 : 0.84),

            settings.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            settings.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            settings.widthAnchor.constraint(equalToConstant: 44),
            settings.heightAnchor.constraint(equalToConstant: 44),

            tutorial.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),
            tutorial.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            tutorial.widthAnchor.constraint(equalToConstant: 44),
            tutorial.heightAnchor.constraint(equalToConstant: 44),
        ])

        play.addTarget(self, action: #selector(tapPlay), for: .touchUpInside)
        progress.addTarget(self, action: #selector(tapProgress), for: .touchUpInside)
        collection.addTarget(self, action: #selector(tapCollection), for: .touchUpInside)
        shop.addTarget(self, action: #selector(tapShop), for: .touchUpInside)
        settings.onTap = { [weak self] in self?.coordinator?.showSettings() }
        tutorial.onTap = { [weak self] in self?.coordinator?.showTutorial() }

        
    }

    @objc private func tapPlay() { XYQHaptics.tap(); coordinator?.showModeSelect() }
    @objc private func tapProgress() { XYQHaptics.tap(); coordinator?.showProgress() }
    @objc private func tapCollection() { XYQHaptics.tap(); coordinator?.showCollection() }
    @objc private func tapShop() { XYQHaptics.tap(); coordinator?.showShop() }
}
