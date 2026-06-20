//
//  XYQBoardView.swift
//  Mahjong Twin Realms
//
//  Renders the tile grid and routes touches to the game logic. Used by both
//  modes; the controller tells it which interaction style is active.
//

import UIKit

protocol XYQBoardViewDelegate: AnyObject {
    // Mode A
    func boardDidTapCell(_ board: XYQBoardView, coord: XYQCoord)
    // Mode B
    func boardDidBeginPath(_ board: XYQBoardView, coord: XYQCoord)
    func boardDidDragToCell(_ board: XYQBoardView, coord: XYQCoord)
    func boardDidEndPath(_ board: XYQBoardView)
}

final class XYQBoardView: UIView {
    weak var delegate: XYQBoardViewDelegate?

    private(set) var cols: Int = 0
    private(set) var rows: Int = 0
    private var mode: XYQMode = .linkMatch

    /// Per-cell tile image views, keyed by tile id for stable identity.
    private var cellViews: [Int: UIImageView] = [:]
    private var faces: [Int: XYQTileFace] = [:]

    private let pathLayer = CAShapeLayer()
    private let pathNodesLayer = CAShapeLayer()
    private let linkLayer = CAShapeLayer()

    private var cellSize: CGSize = .zero
    private var origin: CGPoint = .zero
    private var lastDragged: XYQCoord?

    /// Logic names of objective faces (Mode B) — these tiles get a gold badge.
    private var objectiveFaceNames: Set<String> = []
    /// Decorative badge views keyed by tile id (Mode B objective markers).
    private var badgeViews: [Int: UIView] = [:]

    var tileGap: CGFloat = 3

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        pathLayer.fillColor = nil
        pathLayer.strokeColor = XYQTheme.goldSoft.withAlphaComponent(0.95).cgColor
        pathLayer.lineWidth = 9
        pathLayer.lineCap = .round
        pathLayer.lineJoin = .round
        layer.addSublayer(pathLayer)

        // Numbered nodes drawn on top of the planned-path line (Mode B).
        pathNodesLayer.fillColor = XYQTheme.gold.cgColor
        pathNodesLayer.strokeColor = UIColor.white.withAlphaComponent(0.9).cgColor
        pathNodesLayer.lineWidth = 2
        layer.addSublayer(pathNodesLayer)

        linkLayer.fillColor = nil
        linkLayer.strokeColor = XYQTheme.jadeSoft.cgColor
        linkLayer.lineWidth = 5
        linkLayer.lineCap = .round
        linkLayer.lineJoin = .round
        layer.addSublayer(linkLayer)
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Setup
    func configure(mode: XYQMode, cols: Int, rows: Int) {
        self.mode = mode
        self.cols = cols
        self.rows = rows
        cellViews.values.forEach { $0.removeFromSuperview() }
        cellViews.removeAll()
        faces.removeAll()
        badgeViews.values.forEach { $0.removeFromSuperview() }
        badgeViews.removeAll()
    }

    /// Tell the board which faces are objectives so it can badge them (Mode B).
    func setObjectiveFaces(_ names: Set<String>) {
        objectiveFaceNames = names
    }

    // MARK: Layout maths
    override func layoutSubviews() {
        super.layoutSubviews()
        guard cols > 0, rows > 0 else { return }
        let availW = bounds.width
        let availH = bounds.height
        let cw = (availW - tileGap * CGFloat(cols - 1)) / CGFloat(cols)
        let ratio: CGFloat = 1.3 // tile is taller than wide
        var ch = cw * ratio
        var totalH = ch * CGFloat(rows) + tileGap * CGFloat(rows - 1)
        if totalH > availH {
            ch = (availH - tileGap * CGFloat(rows - 1)) / CGFloat(rows)
            totalH = ch * CGFloat(rows) + tileGap * CGFloat(rows - 1)
        }
        let cwFinal = min(cw, ch / ratio)
        let totalW = cwFinal * CGFloat(cols) + tileGap * CGFloat(cols - 1)
        cellSize = CGSize(width: cwFinal, height: ch)
        origin = CGPoint(x: (availW - totalW) / 2, y: (availH - totalH) / 2)

        // Reposition existing tiles.
        for (id, iv) in cellViews {
            if let coord = currentCoord(forId: id) {
                iv.frame = frameFor(coord)
                // Keep an objective badge pinned to its tile's corner.
                if let badge = badgeViews[id] {
                    let d = max(8, cellSize.width * 0.26)
                    badge.frame = CGRect(x: iv.frame.maxX - d * 0.85, y: iv.frame.minY - d * 0.15,
                                         width: d, height: d)
                    badge.layer.cornerRadius = d / 2
                }
            }
        }
    }

    private var idCoords: [Int: XYQCoord] = [:]

    private func currentCoord(forId id: Int) -> XYQCoord? { idCoords[id] }

    func frameFor(_ c: XYQCoord) -> CGRect {
        CGRect(x: origin.x + CGFloat(c.col) * (cellSize.width + tileGap),
               y: origin.y + CGFloat(c.row) * (cellSize.height + tileGap),
               width: cellSize.width, height: cellSize.height)
    }

    private func coordFor(point: CGPoint) -> XYQCoord? {
        guard cellSize.width > 0 else { return nil }
        let col = Int((point.x - origin.x) / (cellSize.width + tileGap))
        let row = Int((point.y - origin.y) / (cellSize.height + tileGap))
        guard col >= 0, col < cols, row >= 0, row < rows else { return nil }
        // Require the point to fall within the tile (not the gap).
        let f = frameFor(XYQCoord(col: col, row: row))
        guard f.insetBy(dx: -tileGap, dy: -tileGap).contains(point) else { return nil }
        return XYQCoord(col: col, row: row)
    }

    // MARK: Sync from logic
    /// Build/refresh tile views from the current logic snapshot.
    func sync(tiles: [XYQTile]) {
        var present = Set<Int>()
        for t in tiles where !t.isCleared {
            present.insert(t.id)
            idCoords[t.id] = XYQCoord(col: t.x, row: t.y)
            let iv: UIImageView
            if let existing = cellViews[t.id] {
                iv = existing
            } else {
                iv = UIImageView()
                iv.contentMode = .scaleAspectFit
                iv.isUserInteractionEnabled = false
                addSubview(iv)
                cellViews[t.id] = iv
            }
            let drawSize = cellSize == .zero ? CGSize(width: 60, height: 78) : cellSize
            if t.isObstacle {
                // Stone obstacle — render once, never re-skin to a face.
                if faces[t.id] != nil || iv.image == nil {
                    iv.image = XYQAssetManager.shared.obstacleImage(size: drawSize)
                    faces[t.id] = nil
                }
            } else if faces[t.id] != t.face || iv.image == nil {
                iv.image = XYQAssetManager.shared.tileImage(for: t.face, size: drawSize)
                faces[t.id] = t.face
            }
            // Position (animated for gravity moves).
            let target = frameFor(XYQCoord(col: t.x, row: t.y))
            if iv.frame != target {
                UIView.animate(withDuration: 0.22, delay: 0, options: .curveEaseOut) {
                    iv.frame = target
                }
            }
            applyState(t.state, to: iv)
            syncObjectiveBadge(for: t, on: iv)
        }
        // Remove cleared/absent tiles.
        for (id, iv) in cellViews where !present.contains(id) {
            animateClear(iv)
            cellViews.removeValue(forKey: id)
            faces.removeValue(forKey: id)
            idCoords.removeValue(forKey: id)
            badgeViews[id]?.removeFromSuperview()
            badgeViews.removeValue(forKey: id)
        }
    }

    /// Adds/updates a small gold corner badge on objective tiles (Mode B).
    private func syncObjectiveBadge(for t: XYQTile, on iv: UIImageView) {
        let isObjective = !t.isObstacle && objectiveFaceNames.contains(t.face.logicName)
        if isObjective {
            let badge: UIView
            if let existing = badgeViews[t.id] {
                badge = existing
            } else {
                badge = UIView()
                badge.backgroundColor = XYQTheme.gold
                badge.layer.borderColor = UIColor.white.withAlphaComponent(0.9).cgColor
                badge.layer.borderWidth = 1.5
                badge.isUserInteractionEnabled = false
                addSubview(badge)
                badgeViews[t.id] = badge
            }
            let d = max(8, cellSize.width * 0.26)
            let f = iv.frame
            badge.frame = CGRect(x: f.maxX - d * 0.85, y: f.minY - d * 0.15, width: d, height: d)
            badge.layer.cornerRadius = d / 2
        } else if let b = badgeViews[t.id] {
            b.removeFromSuperview()
            badgeViews.removeValue(forKey: t.id)
        }
    }

    /// Refresh tile images at the correct resolution after first layout.
    func refreshImages(tiles: [XYQTile]) {
        guard cellSize != .zero else { return }
        for t in tiles where !t.isCleared {
            guard let iv = cellViews[t.id] else { continue }
            if t.isObstacle {
                iv.image = XYQAssetManager.shared.obstacleImage(size: cellSize)
            } else {
                iv.image = XYQAssetManager.shared.tileImage(for: t.face, size: cellSize)
            }
            syncObjectiveBadge(for: t, on: iv)
        }
    }

    private func applyState(_ state: XYQTileState, to iv: UIImageView) {
        switch state {
        case .selected:
            iv.layer.borderWidth = 3
            iv.layer.borderColor = XYQTheme.gold.cgColor
            iv.layer.cornerRadius = cellSize.width * 0.16
            iv.transform = CGAffineTransform(scaleX: 1.06, y: 1.06)
            iv.layer.shadowColor = XYQTheme.gold.cgColor
            iv.layer.shadowRadius = 8
            iv.layer.shadowOpacity = 0.7
            iv.layer.shadowOffset = .zero
        default:
            iv.layer.borderWidth = 0
            iv.transform = .identity
            iv.layer.shadowOpacity = 0
        }
    }

    private func animateClear(_ iv: UIImageView) {
        UIView.animate(withDuration: 0.28, animations: {
            iv.transform = CGAffineTransform(scaleX: 0.2, y: 0.2)
            iv.alpha = 0
        }, completion: { _ in iv.removeFromSuperview() })
    }

    func shake(coord: XYQCoord) {
        guard let id = idCoords.first(where: { $0.value == coord })?.key,
              let iv = cellViews[id] else { return }
        let anim = CAKeyframeAnimation(keyPath: "transform.translation.x")
        anim.values = [-8, 8, -6, 6, -3, 0]
        anim.duration = 0.35
        iv.layer.add(anim, forKey: "shake")
    }

    // MARK: Link path flash (Mode A)
    func flashLink(path: [XYQCoord], completion: @escaping () -> Void) {
        guard path.count >= 2 else { completion(); return }
        let bezier = UIBezierPath()
        for (i, c) in path.enumerated() {
            // Border coords have col/row == -1 or == cols/rows; clamp to edge centre.
            let pt = centerForPathCoord(c)
            if i == 0 { bezier.move(to: pt) } else { bezier.addLine(to: pt) }
        }
        linkLayer.path = bezier.cgPath
        linkLayer.opacity = 1
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1; fade.toValue = 0
        fade.beginTime = CACurrentMediaTime() + 0.25
        fade.duration = 0.25
        fade.fillMode = .forwards
        fade.isRemovedOnCompletion = false
        linkLayer.add(fade, forKey: "fade")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.linkLayer.path = nil
            self.linkLayer.opacity = 0
            completion()
        }
    }

    private func centerForPathCoord(_ c: XYQCoord) -> CGPoint {
        // Clamp border coords (-1 or == dim) to just outside the grid.
        let col = max(-1, min(cols, c.col))
        let row = max(-1, min(rows, c.row))
        let x = origin.x + (CGFloat(col) + 0.5) * (cellSize.width + tileGap) - tileGap / 2
        let y = origin.y + (CGFloat(row) + 0.5) * (cellSize.height + tileGap) - tileGap / 2
        return CGPoint(x: x, y: y)
    }

    // MARK: Path planning overlay (Mode B)
    func updatePlannedPath(_ coords: [XYQCoord]) {
        guard !coords.isEmpty else {
            pathLayer.path = nil
            pathNodesLayer.path = nil
            return
        }
        let line = UIBezierPath()
        let nodes = UIBezierPath()
        let nodeR = max(4, cellSize.width * 0.14)
        for (i, c) in coords.enumerated() {
            let pt = CGPoint(x: frameFor(c).midX, y: frameFor(c).midY)
            if i == 0 { line.move(to: pt) } else { line.addLine(to: pt) }
            nodes.append(UIBezierPath(ovalIn: CGRect(x: pt.x - nodeR, y: pt.y - nodeR,
                                                     width: nodeR * 2, height: nodeR * 2)))
        }
        pathLayer.path = line.cgPath
        pathNodesLayer.path = nodes.cgPath
    }

    // MARK: Touch handling
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let p = touches.first?.location(in: self), let c = coordFor(point: p) else { return }
        if mode == .linkMatch {
            delegate?.boardDidTapCell(self, coord: c)
        } else {
            lastDragged = c
            delegate?.boardDidBeginPath(self, coord: c)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard mode == .pathStrategy,
              let p = touches.first?.location(in: self), let c = coordFor(point: p) else { return }
        if c != lastDragged {
            lastDragged = c
            delegate?.boardDidDragToCell(self, coord: c)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if mode == .pathStrategy {
            lastDragged = nil
            delegate?.boardDidEndPath(self)
        }
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if mode == .pathStrategy {
            lastDragged = nil
            delegate?.boardDidEndPath(self)
        }
    }
}
