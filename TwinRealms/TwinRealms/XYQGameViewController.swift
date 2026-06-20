//
//  XYQGameViewController.swift
//  Mahjong Twin Realms
//
//  Drives a single level for either mode. Fully interactive — every tile is
//  removed by an explicit player action; there is no autoplay or simulation.
//

import UIKit

final class XYQGameViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?

    private let mode: XYQMode
    private let level: Int
    private let logic: XYQGameLogic

    // HUD
    private let topBar: XYQTopBar
    private let objectivePanel = XYQPanel()
    private let objectiveLabel = UILabel()
    private let metricLabel = UILabel()       // moves left / matches
    private let progressTrack = UIView()
    private let progressFill = UIView()
    private var progressFillWidth: NSLayoutConstraint!

    private let board = XYQBoardView()
    private let hintButton = XYQButton(title: "Hint", style: .secondary)
    private let shuffleButton = XYQButton(title: "Shuffle", style: .secondary)
    private let confirmButton = XYQButton(title: "Execute Path", style: .gold)

    /// Mode B live planning preview (chain length + score preview).
    private let previewPanel = XYQPanel()
    private let previewLabel = UILabel()

    private var didInitialLayout = false
    private var elapsedScore = 0

    /// Mode-specific accent: Mode A reads jade-green, Mode B reads gold —
    /// reinforces that these are two distinct game systems at a glance.
    private var accent: UIColor { mode == .linkMatch ? XYQTheme.jade : XYQTheme.gold }
    private var accentSoft: UIColor { mode == .linkMatch ? XYQTheme.jadeSoft : XYQTheme.goldSoft }

    init(mode: XYQMode, level: Int) {
        self.mode = mode
        self.level = level
        self.logic = XYQGameLogic(mode: mode, level: level)
        self.topBar = XYQTopBar(title: "Level \(level)")
        super.init(backgroundImageName: "board_bg")
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        logic.delegate = self
        buildHUD()
        buildBoard()
        buildControls()
        refreshHUD()
        // Record discoveries for the Collection screen.
        for t in logic.allTiles { XYQStore.discover(t.face) }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if !didInitialLayout && board.bounds.width > 0 {
            didInitialLayout = true
            board.sync(tiles: logic.allTiles)
            board.setNeedsLayout()
            board.layoutIfNeeded()
            board.refreshImages(tiles: logic.allTiles)
        }
    }

    // MARK: HUD
    private func buildHUD() {
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.showsCoins = true
        topBar.refreshCoins()
        topBar.onBack = { [weak self] in self?.confirmQuit() }
        view.addSubview(topBar)

        objectivePanel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(objectivePanel)

        objectiveLabel.font = XYQTheme.body(14)
        objectiveLabel.textColor = XYQTheme.textSecondary
        objectiveLabel.numberOfLines = 2
        objectiveLabel.translatesAutoresizingMaskIntoConstraints = false

        metricLabel.font = XYQTheme.mono(20)
        metricLabel.textColor = accent
        metricLabel.textAlignment = .right
        metricLabel.translatesAutoresizingMaskIntoConstraints = false

        progressTrack.backgroundColor = XYQTheme.backgroundDeep
        progressTrack.layer.cornerRadius = 3
        progressTrack.clipsToBounds = true
        progressTrack.translatesAutoresizingMaskIntoConstraints = false
        progressFill.backgroundColor = accent
        progressFill.translatesAutoresizingMaskIntoConstraints = false
        progressTrack.addSubview(progressFill)

        [objectiveLabel, metricLabel, progressTrack].forEach { objectivePanel.addSubview($0) }

        progressFillWidth = progressFill.widthAnchor.constraint(equalToConstant: 0)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 56),

            objectivePanel.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 8),
            objectivePanel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            objectivePanel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            objectivePanel.heightAnchor.constraint(equalToConstant: 78),

            objectiveLabel.leadingAnchor.constraint(equalTo: objectivePanel.leadingAnchor, constant: 16),
            objectiveLabel.topAnchor.constraint(equalTo: objectivePanel.topAnchor, constant: 14),
            objectiveLabel.trailingAnchor.constraint(equalTo: metricLabel.leadingAnchor, constant: -12),

            metricLabel.trailingAnchor.constraint(equalTo: objectivePanel.trailingAnchor, constant: -16),
            metricLabel.topAnchor.constraint(equalTo: objectivePanel.topAnchor, constant: 12),
            metricLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 60),

            progressTrack.leadingAnchor.constraint(equalTo: objectivePanel.leadingAnchor, constant: 16),
            progressTrack.trailingAnchor.constraint(equalTo: objectivePanel.trailingAnchor, constant: -16),
            progressTrack.bottomAnchor.constraint(equalTo: objectivePanel.bottomAnchor, constant: -14),
            progressTrack.heightAnchor.constraint(equalToConstant: 6),

            progressFill.leadingAnchor.constraint(equalTo: progressTrack.leadingAnchor),
            progressFill.topAnchor.constraint(equalTo: progressTrack.topAnchor),
            progressFill.bottomAnchor.constraint(equalTo: progressTrack.bottomAnchor),
            progressFillWidth,
        ])
    }

    private func buildBoard() {
        board.translatesAutoresizingMaskIntoConstraints = false
        board.delegate = self
        board.configure(mode: mode, cols: logic.cols, rows: logic.rows)
        if mode == .pathStrategy {
            board.setObjectiveFaces(logic.objectiveFaceSet)
        }
        view.addSubview(board)

        NSLayoutConstraint.activate([
            board.topAnchor.constraint(equalTo: objectivePanel.bottomAnchor, constant: 14),
            board.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            board.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
        ])
    }

    private func buildControls() {
        hintButton.translatesAutoresizingMaskIntoConstraints = false
        shuffleButton.translatesAutoresizingMaskIntoConstraints = false
        confirmButton.translatesAutoresizingMaskIntoConstraints = false

        let stack: UIStackView
        if mode == .linkMatch {
            stack = UIStackView(arrangedSubviews: [hintButton, shuffleButton])
            hintButton.setTitle("Hint  (10)")
            shuffleButton.setTitle("Shuffle  (15)")
        } else {
            stack = UIStackView(arrangedSubviews: [hintButton, confirmButton])
            hintButton.setTitle("Hint  (10)")
            confirmButton.isEnabled = false   // enabled once a valid chain is planned
        }
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            stack.heightAnchor.constraint(equalToConstant: 54),
        ])

        if mode == .pathStrategy {
            // Live "planning" readout — makes Mode B's plan-then-execute loop
            // visibly different from Mode A's instant tap-to-match.
            previewPanel.translatesAutoresizingMaskIntoConstraints = false
            previewLabel.font = XYQTheme.body(15)
            previewLabel.textColor = XYQTheme.textSecondary
            previewLabel.textAlignment = .center
            previewLabel.numberOfLines = 1
            previewLabel.translatesAutoresizingMaskIntoConstraints = false
            previewPanel.addSubview(previewLabel)
            view.addSubview(previewPanel)
            NSLayoutConstraint.activate([
                previewPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
                previewPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
                previewPanel.bottomAnchor.constraint(equalTo: stack.topAnchor, constant: -10),
                previewPanel.heightAnchor.constraint(equalToConstant: 44),
                previewLabel.leadingAnchor.constraint(equalTo: previewPanel.leadingAnchor, constant: 12),
                previewLabel.trailingAnchor.constraint(equalTo: previewPanel.trailingAnchor, constant: -12),
                previewLabel.centerYAnchor.constraint(equalTo: previewPanel.centerYAnchor),
                board.bottomAnchor.constraint(equalTo: previewPanel.topAnchor, constant: -12),
            ])
            updatePlanPreview()
        } else {
            board.bottomAnchor.constraint(equalTo: stack.topAnchor, constant: -14).isActive = true
        }

        hintButton.addTarget(self, action: #selector(tapHint), for: .touchUpInside)
        shuffleButton.addTarget(self, action: #selector(tapShuffle), for: .touchUpInside)
        confirmButton.addTarget(self, action: #selector(tapConfirm), for: .touchUpInside)
    }

    /// Refresh the Mode B planning preview panel and Execute button state.
    private func updatePlanPreview() {
        guard mode == .pathStrategy else { return }
        let n = logic.plannedPath.count
        if n == 0 {
            previewLabel.text = "Drag across related tiles to plan a chain"
            previewLabel.textColor = XYQTheme.textMuted
            confirmButton.isEnabled = false
        } else if n < logic.minChainLength {
            previewLabel.text = "Chain: \(n)/\(logic.minChainLength) — keep dragging"
            previewLabel.textColor = XYQTheme.textSecondary
            confirmButton.isEnabled = false
        } else {
            let hits = logic.plannedObjectiveHits
            let hitTxt = hits > 0 ? "  ·  ★\(hits) objective" : ""
            previewLabel.text = "Chain \(n)  ·  +\(logic.plannedChainGain) pts\(hitTxt)"
            previewLabel.textColor = XYQTheme.goldSoft
            confirmButton.isEnabled = true
        }
    }

    // MARK: HUD refresh
    private func refreshHUD() {
        switch mode {
        case .linkMatch:
            objectiveLabel.text = "Clear all tiles by linking identical pairs with up to two turns."
            metricLabel.text = "\(logic.remainingTileCount)"
        case .pathStrategy:
            let parts = logic.targetFaces.map { (face, remaining) -> String in
                "\(displayName(face)) ×\(max(remaining, 0))"
            }
            objectiveLabel.text = "Clear: " + (parts.isEmpty ? "—" : parts.joined(separator: ", "))
            metricLabel.text = "\(logic.movesRemaining) ⟳"
        }
        let p = logic.progress
        view.layoutIfNeeded()
        progressFillWidth.constant = max(0, progressTrack.bounds.width * p)
        UIView.animate(withDuration: 0.25) { self.view.layoutIfNeeded() }
    }

    private func displayName(_ f: XYQTileFace) -> String {
        let suit: String
        switch f.suit {
        case .bamboo: suit = "Bamboo"
        case .circle: suit = "Circle"
        case .wan: suit = "Char"
        }
        return "\(suit) \(f.value)"
    }

    // MARK: Controls
    @objc private func tapHint() {
        guard XYQStore.coins >= 10 else { showToast("Not enough coins"); XYQHaptics.warning(); return }
        if mode == .linkMatch {
            if let (a, b) = logic.findHint() {
                XYQStore.coins -= 10; topBar.refreshCoins()
                board.shake(coord: a); board.shake(coord: b)
                pulse(coord: a); pulse(coord: b)
            } else {
                showToast("No moves — shuffling")
                logic.reshuffleRemaining(); board.sync(tiles: logic.allTiles)
            }
        } else {
            // Mode B hint: briefly highlight a valid starting tile.
            XYQStore.coins -= 10; topBar.refreshCoins()
            if let start = firstChainStart() { pulse(coord: start) }
        }
        XYQHaptics.tap()
    }

    private func firstChainStart() -> XYQCoord? {
        for t in logic.allTiles where t.isPlayable {
            let c = XYQCoord(col: t.x, row: t.y)
            let neigh = [XYQCoord(col: c.col+1, row: c.row), XYQCoord(col: c.col-1, row: c.row),
                         XYQCoord(col: c.col, row: c.row+1), XYQCoord(col: c.col, row: c.row-1)]
            for n in neigh {
                if let nt = logic.tile(at: n), nt.isPlayable,
                   (nt.face.suit == t.face.suit || nt.face.value == t.face.value) {
                    return c
                }
            }
        }
        return nil
    }

    private func pulse(coord: XYQCoord) {
        let f = board.frameFor(coord)
        let ring = UIView(frame: f)
        ring.layer.borderColor = XYQTheme.goldSoft.cgColor
        ring.layer.borderWidth = 3
        ring.layer.cornerRadius = f.width * 0.16
        ring.isUserInteractionEnabled = false
        board.addSubview(ring)
        UIView.animate(withDuration: 0.6, animations: {
            ring.transform = CGAffineTransform(scaleX: 1.25, y: 1.25)
            ring.alpha = 0
        }, completion: { _ in ring.removeFromSuperview() })
    }

    @objc private func tapShuffle() {
        guard mode == .linkMatch else { return }
        guard XYQStore.coins >= 15 else { showToast("Not enough coins"); XYQHaptics.warning(); return }
        XYQStore.coins -= 15; topBar.refreshCoins()
        logic.reshuffleRemaining()
        board.sync(tiles: logic.allTiles)
        board.refreshImages(tiles: logic.allTiles)
        XYQHaptics.soft()
    }

    @objc private func tapConfirm() {
        guard mode == .pathStrategy else { return }
        let result = logic.confirmPath()
        board.updatePlannedPath([])
        switch result {
        case .pathExecuted(_, let gained):
            elapsedScore += gained
            XYQHaptics.success()
            board.sync(tiles: logic.allTiles)
            refreshHUD()
        case .invalidPath(let reason):
            showToast(reason)
            board.sync(tiles: logic.allTiles)
            XYQHaptics.warning()
        default: break
        }
        updatePlanPreview()
    }

    // MARK: Quit
    private func confirmQuit() {
        let alert = UIAlertController(title: "Leave Level?",
                                      message: "Your progress on this level will be lost.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Stay", style: .cancel))
        alert.addAction(UIAlertAction(title: "Leave", style: .destructive) { [weak self] _ in
            self?.coordinator?.pop()
        })
        present(alert, animated: true)
    }

    // MARK: Toast
    private func showToast(_ text: String) {
        let label = PaddingLabel()
        label.text = text
        label.font = XYQTheme.body(14)
        label.textColor = .white
        label.backgroundColor = XYQTheme.surfaceRaised.withAlphaComponent(0.96)
        label.layer.cornerRadius = 14
        label.clipsToBounds = true
        label.alpha = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.bottomAnchor.constraint(equalTo: board.bottomAnchor, constant: -20),
        ])
        UIView.animate(withDuration: 0.2, animations: { label.alpha = 1 }) { _ in
            UIView.animate(withDuration: 0.3, delay: 1.1) { label.alpha = 0 } completion: { _ in
                label.removeFromSuperview()
            }
        }
    }

    // MARK: Win/lose flow
    private func finish(won: Bool) {
        let stars = computeStars(won: won)
        var coinsEarned = 0
        if won {
            coinsEarned = 30 + stars * 15 + level
            XYQStore.coins += coinsEarned
            XYQStore.setHighestLevel(level + 1, mode: mode)
            XYQStore.setStars(stars, level: level, mode: mode)
        }
        let score = mode == .pathStrategy ? logic.score : (logic.matchesMade * 20)
        coordinator?.showResult(mode: mode, level: level, won: won,
                                stars: stars, score: score, coins: coinsEarned)
    }

    private func computeStars(won: Bool) -> Int {
        guard won else { return 0 }
        switch mode {
        case .linkMatch:
            // More stars for fewer leftover reshuffles (proxy: combo).
            if logic.comboStreak >= 4 { return 3 }
            if logic.comboStreak >= 2 { return 2 }
            return 1
        case .pathStrategy:
            if logic.movesRemaining >= 4 { return 3 }
            if logic.movesRemaining >= 2 { return 2 }
            return 1
        }
    }
}

// MARK: - Board delegate
extension XYQGameViewController: XYQBoardViewDelegate {
    func boardDidTapCell(_ board: XYQBoardView, coord: XYQCoord) {
        guard mode == .linkMatch else { return }
        let result = logic.tapLink(at: coord)
        switch result {
        case .selected, .deselected:
            self.board.sync(tiles: logic.allTiles)
            XYQHaptics.tap()
        case .matched(_, _, let path):
            XYQHaptics.success()
            self.board.flashLink(path: path) { [weak self] in
                guard let self = self else { return }
                self.board.sync(tiles: self.logic.allTiles)
                self.refreshHUD()
            }
        case .rejected:
            XYQHaptics.warning()
            self.board.shake(coord: coord)
        default: break
        }
    }

    func boardDidBeginPath(_ board: XYQBoardView, coord: XYQCoord) {
        guard mode == .pathStrategy else { return }
        _ = logic.beginPath(at: coord)
        self.board.sync(tiles: logic.allTiles)
        self.board.updatePlannedPath(logic.plannedPath)
        updatePlanPreview()
        XYQHaptics.tap()
    }

    func boardDidDragToCell(_ board: XYQBoardView, coord: XYQCoord) {
        guard mode == .pathStrategy else { return }
        if logic.extendPath(to: coord) {
            self.board.sync(tiles: logic.allTiles)
            self.board.updatePlannedPath(logic.plannedPath)
            updatePlanPreview()
            XYQHaptics.soft()
        }
    }

    func boardDidEndPath(_ board: XYQBoardView) {
        guard mode == .pathStrategy else { return }
        // Path stays planned until the player taps Execute; if it's a single
        // stray tap, clear it.
        if logic.plannedPath.count < 2 {
            logic.cancelPath()
            self.board.sync(tiles: logic.allTiles)
            self.board.updatePlannedPath([])
        }
        updatePlanPreview()
    }
}

// MARK: - Game logic delegate
extension XYQGameViewController: XYQGameLogicDelegate {
    func gameDidWin(_ logic: XYQGameLogic) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            self?.finish(won: true)
        }
    }
    func gameDidLose(_ logic: XYQGameLogic, reason: String) {
        showToast(reason)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            self?.finish(won: false)
        }
    }
    func gameDidUpdateObjective(_ logic: XYQGameLogic) {
        refreshHUD()
    }
}

// MARK: - Padding label for toasts
final class PaddingLabel: UILabel {
    private let inset = UIEdgeInsets(top: 10, left: 18, bottom: 10, right: 18)
    override func drawText(in rect: CGRect) { super.drawText(in: rect.inset(by: inset)) }
    override var intrinsicContentSize: CGSize {
        let s = super.intrinsicContentSize
        return CGSize(width: s.width + inset.left + inset.right,
                      height: s.height + inset.top + inset.bottom)
    }
}
