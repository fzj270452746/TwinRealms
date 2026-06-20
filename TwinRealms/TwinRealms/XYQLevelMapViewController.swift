//
//  XYQLevelMapViewController.swift
//  Mahjong Twin Realms
//

import UIKit

final class XYQLevelMapViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?
    private let mode: XYQMode
    private let topBar: XYQTopBar
    private let scroll = UIScrollView()
    private let content = UIView()

    private let totalLevels = 60
    private var contentBottomConstraint: NSLayoutConstraint?

    init(mode: XYQMode) {
        self.mode = mode
        self.topBar = XYQTopBar(title: mode == .linkMatch ? "Link Match" : "Path Strategy")
        super.init(backgroundImageName: "menu_bg")
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.showsCoins = true
        topBar.refreshCoins()
        topBar.onBack = { [weak self] in self?.coordinator?.pop() }
        view.addSubview(topBar)

        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.showsVerticalScrollIndicator = false
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)
        view.addSubview(scroll)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 56),

            scroll.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            content.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
        ])

        buildLevelNodes()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        topBar.refreshCoins()
        rebuild()
    }

    private var nodeButtons: [XYQLevelNode] = []

    private func rebuild() {
        contentBottomConstraint?.isActive = false
        contentBottomConstraint = nil
        content.subviews.forEach { $0.removeFromSuperview() }
        nodeButtons.removeAll()
        buildLevelNodes()
    }

    private func buildLevelNodes() {
        let highest = XYQStore.highestLevel(mode: mode)
        let perRow = isPad ? 5 : 3
        let spacing: CGFloat = 18
        let sideInset: CGFloat = 28
        let nodeSize: CGFloat = isPad ? 96 : 92

        var prev: XYQLevelNode?
        for lvl in 1...totalLevels {
            let unlocked = lvl <= highest
            let node = XYQLevelNode(level: lvl, unlocked: unlocked,
                                    stars: XYQStore.stars(level: lvl, mode: mode))
            node.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(node)
            nodeButtons.append(node)
            node.onTap = { [weak self] in
                guard let self = self, unlocked else { XYQHaptics.warning(); return }
                XYQHaptics.tap()
                self.coordinator?.startGame(mode: self.mode, level: lvl)
            }

            let row = (lvl - 1) / perRow
            let col = (lvl - 1) % perRow
            // Serpentine layout for a "journey" feel.
            let actualCol = (row % 2 == 0) ? col : (perRow - 1 - col)

            NSLayoutConstraint.activate([
                node.widthAnchor.constraint(equalToConstant: nodeSize),
                node.heightAnchor.constraint(equalToConstant: nodeSize),
                node.topAnchor.constraint(equalTo: content.topAnchor,
                                          constant: 20 + CGFloat(row) * (nodeSize + spacing)),
            ])
            // Horizontal placement via multiplier against content width.
            let frac = perRow == 1 ? 0.5 : (CGFloat(actualCol) / CGFloat(perRow - 1))
            let cx = NSLayoutConstraint(item: node, attribute: .centerX, relatedBy: .equal,
                                        toItem: content, attribute: .trailing,
                                        multiplier: frac == 0 ? 0.0001 : frac, constant: 0)
            let centerInset = sideInset + nodeSize / 2
            cx.constant = centerInset * (1 - 2 * frac)
            content.addConstraint(cx)

            prev = node
        }
        if let last = prev {
            contentBottomConstraint = content.bottomAnchor.constraint(equalTo: last.bottomAnchor, constant: 40)
            contentBottomConstraint?.isActive = true
        }
    }
}

// MARK: - Level node
final class XYQLevelNode: UIControl {
    var onTap: (() -> Void)?
    private let numberLabel = UILabel()
    private let stars = XYQStarRow(count: 3, size: 10)
    private let lockIcon = UIImageView()

    init(level: Int, unlocked: Bool, stars starCount: Int) {
        super.init(frame: .zero)
        layer.cornerRadius = 20
        layer.cornerCurve = .continuous
        layer.borderWidth = 1.5

        if unlocked {
            backgroundColor = XYQTheme.surfaceRaised
            layer.borderColor = (starCount > 0 ? XYQTheme.gold : XYQTheme.jade).withAlphaComponent(0.6).cgColor
            numberLabel.textColor = XYQTheme.textPrimary
        } else {
            backgroundColor = XYQTheme.surface.withAlphaComponent(0.5)
            layer.borderColor = XYQTheme.stroke.cgColor
            numberLabel.textColor = XYQTheme.textMuted
        }

        numberLabel.text = "\(level)"
        numberLabel.font = XYQTheme.title(22)
        numberLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(numberLabel)

        stars.translatesAutoresizingMaskIntoConstraints = false
        stars.setFilled(starCount)
        addSubview(stars)

        lockIcon.image = UIImage(systemName: "lock.fill")
        lockIcon.tintColor = XYQTheme.textMuted
        lockIcon.contentMode = .scaleAspectFit
        lockIcon.translatesAutoresizingMaskIntoConstraints = false
        lockIcon.isHidden = unlocked
        addSubview(lockIcon)

        NSLayoutConstraint.activate([
            numberLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            numberLabel.centerYAnchor.constraint(equalTo: centerYAnchor, constant: -6),
            stars.centerXAnchor.constraint(equalTo: centerXAnchor),
            stars.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
            lockIcon.centerXAnchor.constraint(equalTo: centerXAnchor),
            lockIcon.centerYAnchor.constraint(equalTo: centerYAnchor),
            lockIcon.widthAnchor.constraint(equalToConstant: 22),
            lockIcon.heightAnchor.constraint(equalToConstant: 22),
        ])
        numberLabel.isHidden = !unlocked
        stars.isHidden = !unlocked

        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc private func tapped() { onTap?() }
    override var isHighlighted: Bool {
        didSet { transform = isHighlighted ? CGAffineTransform(scaleX: 0.92, y: 0.92) : .identity }
    }
}
