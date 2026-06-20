//
//  XYQResultViewController.swift
//  Mahjong Twin Realms
//

import UIKit

final class XYQResultViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?

    private let mode: XYQMode
    private let level: Int
    private let won: Bool
    private let starCount: Int
    private let score: Int
    private let coinsEarned: Int

    init(mode: XYQMode, level: Int, won: Bool, stars: Int, score: Int, coinsEarned: Int) {
        self.mode = mode; self.level = level; self.won = won
        self.starCount = stars; self.score = score; self.coinsEarned = coinsEarned
        super.init(backgroundImageName: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.78)
        backgroundView.isHidden = true

        let panel = XYQPanel()
        panel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panel)

        let titleL = UILabel()
        titleL.text = won ? "Level Complete" : "Level Failed"
        titleL.font = XYQTheme.title(28)
        titleL.textColor = won ? XYQTheme.gold : XYQTheme.textPrimary
        titleL.textAlignment = .center
        titleL.translatesAutoresizingMaskIntoConstraints = false

        let stars = XYQStarRow(count: 3, size: 38)
        stars.setFilled(starCount)
        stars.translatesAutoresizingMaskIntoConstraints = false
        stars.isHidden = !won

        let scoreL = UILabel()
        scoreL.text = "Score  \(score)"
        scoreL.font = XYQTheme.mono(18)
        scoreL.textColor = XYQTheme.textSecondary
        scoreL.textAlignment = .center
        scoreL.translatesAutoresizingMaskIntoConstraints = false

        let coinsL = UILabel()
        coinsL.text = won ? "+ \(coinsEarned) coins" : "No reward"
        coinsL.font = XYQTheme.body(16)
        coinsL.textColor = won ? XYQTheme.goldSoft : XYQTheme.textMuted
        coinsL.textAlignment = .center
        coinsL.translatesAutoresizingMaskIntoConstraints = false

        let primary = XYQButton(title: won ? "Next Level" : "Retry", style: .primary)
        let retry = XYQButton(title: "Replay", style: .secondary)
        let home = XYQButton(title: "Home", style: .ghost)
        [primary, retry, home].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        retry.isHidden = !won  // on loss, primary already is Retry

        let stack = UIStackView(arrangedSubviews: [primary, retry, home])
        stack.axis = .vertical; stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false

        [titleL, stars, scoreL, coinsL, stack].forEach { panel.addSubview($0) }
        NSLayoutConstraint.activate([
            panel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            panel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            panel.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: isPad ? 0.5 : 0.82),

            titleL.topAnchor.constraint(equalTo: panel.topAnchor, constant: 28),
            titleL.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 20),
            titleL.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -20),

            stars.topAnchor.constraint(equalTo: titleL.bottomAnchor, constant: 18),
            stars.centerXAnchor.constraint(equalTo: panel.centerXAnchor),

            scoreL.topAnchor.constraint(equalTo: stars.bottomAnchor, constant: 18),
            scoreL.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 20),
            scoreL.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -20),

            coinsL.topAnchor.constraint(equalTo: scoreL.bottomAnchor, constant: 6),
            coinsL.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 20),
            coinsL.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -20),

            stack.topAnchor.constraint(equalTo: coinsL.bottomAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -24),
        ])

        // Entrance animation.
        panel.transform = CGAffineTransform(scaleX: 0.85, y: 0.85)
        panel.alpha = 0
        UIView.animate(withDuration: 0.4, delay: 0.05, usingSpringWithDamping: 0.75, initialSpringVelocity: 0.4) {
            panel.transform = .identity; panel.alpha = 1
        }
        if won { XYQHaptics.success() } else { XYQHaptics.warning() }

        primary.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            XYQHaptics.tap()
            if self.won { self.coordinator?.advanceLevel(mode: self.mode, from: self.level) }
            else { self.coordinator?.retryLevel(mode: self.mode, level: self.level) }
        }, for: .touchUpInside)
        retry.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            XYQHaptics.tap()
            self.coordinator?.retryLevel(mode: self.mode, level: self.level)
        }, for: .touchUpInside)
        home.addAction(UIAction { [weak self] _ in
            XYQHaptics.tap()
            self?.dismiss(animated: true) { self?.coordinator?.popToHome() }
        }, for: .touchUpInside)
    }
}
