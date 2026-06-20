//
//  XYQProgressViewController.swift
//  Mahjong Twin Realms
//

import UIKit

final class XYQProgressViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?
    private let topBar = XYQTopBar(title: "Progress")

    init() { super.init(backgroundImageName: "menu_bg") }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.onBack = { [weak self] in self?.coordinator?.pop() }
        view.addSubview(topBar)

        let totalStars = XYQStore.totalStars
        let headerPanel = makeStatPanel(big: "★ \(totalStars)", small: "Total Stars Earned",
                                        accent: XYQTheme.gold)

        let linkPanel = makeModePanel(mode: .linkMatch, title: "Link Match")
        let pathPanel = makeModePanel(mode: .pathStrategy, title: "Path Strategy")

        let stack = UIStackView(arrangedSubviews: [headerPanel, linkPanel, pathPanel])
        stack.axis = .vertical; stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 56),

            stack.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 24),
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: isPad ? 0.66 : 0.88),
        ])
    }

    private func makeStatPanel(big: String, small: String, accent: UIColor) -> XYQPanel {
        let panel = XYQPanel()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.heightAnchor.constraint(equalToConstant: 110).isActive = true
        let bigL = UILabel()
        bigL.text = big; bigL.font = XYQTheme.title(40); bigL.textColor = accent
        bigL.textAlignment = .center; bigL.translatesAutoresizingMaskIntoConstraints = false
        let smallL = UILabel()
        smallL.text = small; smallL.font = XYQTheme.body(14); smallL.textColor = XYQTheme.textSecondary
        smallL.textAlignment = .center; smallL.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(bigL); panel.addSubview(smallL)
        NSLayoutConstraint.activate([
            bigL.centerXAnchor.constraint(equalTo: panel.centerXAnchor),
            bigL.topAnchor.constraint(equalTo: panel.topAnchor, constant: 24),
            smallL.centerXAnchor.constraint(equalTo: panel.centerXAnchor),
            smallL.topAnchor.constraint(equalTo: bigL.bottomAnchor, constant: 2),
        ])
        return panel
    }

    private func makeModePanel(mode: XYQMode, title: String) -> XYQPanel {
        let panel = XYQPanel()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.heightAnchor.constraint(equalToConstant: 96).isActive = true

        let highest = XYQStore.highestLevel(mode: mode)
        let cleared = max(0, highest - 1)
        var stars = 0
        for lvl in 1...60 { stars += XYQStore.stars(level: lvl, mode: mode) }

        let titleL = UILabel()
        titleL.text = title; titleL.font = XYQTheme.title(20); titleL.textColor = XYQTheme.textPrimary
        titleL.translatesAutoresizingMaskIntoConstraints = false

        let detailL = UILabel()
        detailL.text = "Levels cleared: \(cleared)   •   ★ \(stars)"
        detailL.font = XYQTheme.body(14); detailL.textColor = XYQTheme.textSecondary
        detailL.translatesAutoresizingMaskIntoConstraints = false

        let track = UIView()
        track.backgroundColor = XYQTheme.backgroundDeep
        track.layer.cornerRadius = 4; track.clipsToBounds = true
        track.translatesAutoresizingMaskIntoConstraints = false
        let fill = UIView()
        fill.backgroundColor = mode == .linkMatch ? XYQTheme.jade : XYQTheme.gold
        fill.translatesAutoresizingMaskIntoConstraints = false
        track.addSubview(fill)

        panel.addSubview(titleL); panel.addSubview(detailL); panel.addSubview(track)
        let frac = CGFloat(cleared) / 60.0
        NSLayoutConstraint.activate([
            titleL.topAnchor.constraint(equalTo: panel.topAnchor, constant: 16),
            titleL.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 18),
            detailL.topAnchor.constraint(equalTo: titleL.bottomAnchor, constant: 4),
            detailL.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 18),

            track.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 18),
            track.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -18),
            track.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -16),
            track.heightAnchor.constraint(equalToConstant: 8),

            fill.leadingAnchor.constraint(equalTo: track.leadingAnchor),
            fill.topAnchor.constraint(equalTo: track.topAnchor),
            fill.bottomAnchor.constraint(equalTo: track.bottomAnchor),
            fill.widthAnchor.constraint(equalTo: track.widthAnchor, multiplier: max(0.01, frac)),
        ])
        return panel
    }
}
