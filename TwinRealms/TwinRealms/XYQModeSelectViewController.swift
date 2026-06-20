//
//  XYQModeSelectViewController.swift
//  Mahjong Twin Realms
//

import UIKit

final class XYQModeSelectViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?
    private let topBar = XYQTopBar(title: "Select Realm")

    init() { super.init(backgroundImageName: "menu_bg") }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.onBack = { [weak self] in self?.coordinator?.pop() }
        view.addSubview(topBar)

        let linkCard = makeCard(
            title: "Link Match",
            subtitle: "PATH ELIMINATION",
            blurb: "Connect two identical tiles with a clear path of up to two turns. Spatial reasoning under pressure.",
            faces: [XYQTileFace(suit: .bamboo, value: 3), XYQTileFace(suit: .bamboo, value: 3)],
            accent: XYQTheme.jade,
            mode: .linkMatch)

        let pathCard = makeCard(
            title: "Path Strategy",
            subtitle: "ROUTE PLANNING",
            blurb: "Plan a chain through related tiles, then execute. Limited moves, target objectives, deep planning.",
            faces: [XYQTileFace(suit: .circle, value: 6), XYQTileFace(suit: .wan, value: 6)],
            accent: XYQTheme.gold,
            mode: .pathStrategy)

        let stack = UIStackView(arrangedSubviews: [linkCard, pathCard])
        stack.axis = .vertical
        stack.spacing = 20
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 56),

            stack.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -28),
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: isPad ? 0.66 : 0.88),
        ])
    }

    private func makeCard(title: String, subtitle: String, blurb: String,
                          faces: [XYQTileFace], accent: UIColor, mode: XYQMode) -> XYQPanel {
        let panel = XYQPanel()
        panel.translatesAutoresizingMaskIntoConstraints = false

        let accentBar = UIView()
        accentBar.backgroundColor = accent
        accentBar.layer.cornerRadius = 2
        accentBar.translatesAutoresizingMaskIntoConstraints = false

        let titleL = UILabel()
        titleL.text = title
        titleL.font = XYQTheme.title(24)
        titleL.textColor = XYQTheme.textPrimary
        titleL.translatesAutoresizingMaskIntoConstraints = false

        let subL = UILabel()
        subL.text = subtitle
        subL.font = XYQTheme.body(12)
        subL.textColor = accent
        subL.translatesAutoresizingMaskIntoConstraints = false

        let blurbL = UILabel()
        blurbL.text = blurb
        blurbL.font = XYQTheme.body(14)
        blurbL.textColor = XYQTheme.textSecondary
        blurbL.numberOfLines = 0
        blurbL.translatesAutoresizingMaskIntoConstraints = false

        // Two real tiles previewing the mode's "match" concept.
        let tileRow = UIView()
        tileRow.translatesAutoresizingMaskIntoConstraints = false
        for (i, f) in faces.enumerated() {
            let iv = UIImageView(image: XYQAssetManager.shared.tileImage(for: f, size: CGSize(width: 120, height: 156)))
            iv.contentMode = .scaleAspectFit
            iv.translatesAutoresizingMaskIntoConstraints = false
            tileRow.addSubview(iv)
            NSLayoutConstraint.activate([
                iv.topAnchor.constraint(equalTo: tileRow.topAnchor),
                iv.bottomAnchor.constraint(equalTo: tileRow.bottomAnchor),
                iv.widthAnchor.constraint(equalToConstant: 58),
                iv.leadingAnchor.constraint(equalTo: tileRow.leadingAnchor, constant: CGFloat(i) * 66),
            ])
        }

        let playBtn = XYQButton(title: "Enter", style: mode == .linkMatch ? .primary : .gold)
        playBtn.translatesAutoresizingMaskIntoConstraints = false
        playBtn.addAction(UIAction { [weak self] _ in
            XYQHaptics.tap()
            self?.coordinator?.showLevelMap(mode: mode)
        }, for: .touchUpInside)

        [accentBar, titleL, subL, blurbL, tileRow, playBtn].forEach { panel.addSubview($0) }
        NSLayoutConstraint.activate([
            accentBar.topAnchor.constraint(equalTo: panel.topAnchor, constant: 22),
            accentBar.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 22),
            accentBar.widthAnchor.constraint(equalToConstant: 4),
            accentBar.heightAnchor.constraint(equalToConstant: 44),

            titleL.topAnchor.constraint(equalTo: panel.topAnchor, constant: 20),
            titleL.leadingAnchor.constraint(equalTo: accentBar.trailingAnchor, constant: 14),
            subL.topAnchor.constraint(equalTo: titleL.bottomAnchor, constant: 2),
            subL.leadingAnchor.constraint(equalTo: titleL.leadingAnchor),

            tileRow.topAnchor.constraint(equalTo: accentBar.bottomAnchor, constant: 16),
            tileRow.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 22),
            tileRow.widthAnchor.constraint(equalToConstant: 124),
            tileRow.heightAnchor.constraint(equalToConstant: 80),

            blurbL.topAnchor.constraint(equalTo: tileRow.topAnchor),
            blurbL.leadingAnchor.constraint(equalTo: tileRow.trailingAnchor, constant: 14),
            blurbL.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -22),

            playBtn.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 22),
            playBtn.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -22),
            playBtn.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -20),
            playBtn.topAnchor.constraint(greaterThanOrEqualTo: tileRow.bottomAnchor, constant: 16),
        ])
        return panel
    }
}
