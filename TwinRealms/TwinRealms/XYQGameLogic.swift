//
//  XYQGameLogic.swift
//  Mahjong Twin Realms
//
//  Single GameLogic architecture (per design doc).
//  Holds the board for BOTH gameplay modes and exposes a clean API the
//  view controller drives. No autoplay, no replay simulation — every move
//  is initiated by the player.
//
//  MODE A  LINK MATCH    : tap two identical tiles connectable by a path
//                          with at most 2 turns (classic Shisen-Sho rule,
//                          routed through empty cells incl. a 1-cell border).
//  MODE B  PATH STRATEGY : drag to plan a chain of related tiles, confirm to
//                          execute; limited moves + target objectives.
//

import CoreGraphics
import Foundation

enum XYQMode: Int {
    case linkMatch = 0   // Mode A
    case pathStrategy = 1 // Mode B
}

/// Integer grid coordinate (column, row).
struct XYQCoord: Equatable, Hashable {
    var col: Int
    var row: Int
}

/// Result of attempting an action, surfaced to the view layer.
enum XYQMoveResult: Equatable {
    case none
    case selected(XYQCoord)
    case deselected(XYQCoord)
    case matched(a: XYQCoord, b: XYQCoord, path: [XYQCoord])
    case rejected(reason: String)
    case pathExecuted(cleared: [XYQCoord], gained: Int)
    case invalidPath(reason: String)
}

protocol XYQGameLogicDelegate: AnyObject {
    func gameDidWin(_ logic: XYQGameLogic)
    func gameDidLose(_ logic: XYQGameLogic, reason: String)
    func gameDidUpdateObjective(_ logic: XYQGameLogic)
}

final class XYQGameLogic {

    // MARK: Configuration
    let mode: XYQMode
    let cols: Int
    let rows: Int
    let level: Int

    /// Classic Shisen-Sho connectivity: at most 2 turns (3 straight segments).
    private let maxTurns = 2

    weak var delegate: XYQGameLogicDelegate?

    // MARK: State
    /// grid[row][col] — nil means the cell is empty (cleared or never filled).
    private(set) var grid: [[XYQTile?]]
    private(set) var selected: [XYQCoord] = []
    private var nextId = 0

    // Mode A scoring
    private(set) var matchesMade = 0
    private(set) var comboStreak = 0

    // Mode B objective + budget
    private(set) var movesRemaining = 0
    private(set) var targetFaces: [XYQTileFace: Int] = [:]   // face -> remaining count to clear
    private(set) var score = 0
    /// In-progress drag path for Mode B (ordered tile coords).
    private(set) var plannedPath: [XYQCoord] = []
    /// Logic names of the objective faces (for the view layer's gold badges).
    private(set) var objectiveFaceSet: Set<String> = []

    /// Minimum chain length required before a path can be executed (Mode B).
    let minChainLength = 3

    /// Preview of the score the current planned chain would award if executed.
    var plannedChainGain: Int {
        guard plannedPath.count >= minChainLength else { return 0 }
        return plannedPath.count * (10 + (plannedPath.count - minChainLength) * 2)
    }

    /// How many of the planned chain's tiles count toward the objective.
    var plannedObjectiveHits: Int {
        plannedPath.compactMap { tile(at: $0)?.face.logicName }
            .filter { objectiveFaceSet.contains($0) }.count
    }

    // MARK: Init
    init(mode: XYQMode, level: Int) {
        self.mode = mode
        self.level = level

        // Difficulty scales gently with level; iPad simply renders the same
        // logical board larger (handled in the view layer).
        switch mode {
        case .linkMatch:
            // Even cell count so a full board always pairs up.
            // Width grows with level (8→10→12), height fixed; rows*cols stays even.
            let widthStep = min(level / 3, 2)        // 0,1,2
            self.cols = 8 + widthStep * 2            // 8, 10, 12
            self.rows = 10
        case .pathStrategy:
            self.cols = 7
            self.rows = 9
        }
        self.grid = Array(repeating: Array(repeating: nil, count: cols), count: rows)
        generateBoard()
    }

    // MARK: - Board access helpers
    func tile(at c: XYQCoord) -> XYQTile? {
        guard c.row >= 0, c.row < rows, c.col >= 0, c.col < cols else { return nil }
        return grid[c.row][c.col]
    }

    var remainingTileCount: Int {
        grid.flatMap { $0 }.compactMap { $0 }.filter { !$0.isCleared }.count
    }

    var allTiles: [XYQTile] {
        grid.flatMap { $0 }.compactMap { $0 }
    }

    private func makeTile(face: XYQTileFace, col: Int, row: Int, state: XYQTileState = .normal) -> XYQTile {
        defer { nextId += 1 }
        return XYQTile(id: nextId, face: face, x: col, y: row, state: state, zIndex: 0)
    }

    // MARK: - Generation
    private func generateBoard() {
        switch mode {
        case .linkMatch:   generateLinkBoard()
        case .pathStrategy: generatePathBoard()
        }
    }

    /// Mode A: fill the whole interior with an even number of every chosen face.
    private func generateLinkBoard() {
        let cellCount = cols * rows
        let pairCount = cellCount / 2

        // Pick a face pool sized to difficulty (more variety = harder).
        let variety = min(9 + level, XYQTileFace.all.count)
        let pool = Array(XYQTileFace.all.shuffled().prefix(variety))

        var faces: [XYQTileFace] = []
        var i = 0
        while faces.count < pairCount * 2 {
            let f = pool[i % pool.count]
            faces.append(f); faces.append(f)   // always in pairs
            i += 1
        }
        faces = Array(faces.prefix(pairCount * 2)).shuffled()

        var idx = 0
        for r in 0..<rows {
            for c in 0..<cols {
                if idx < faces.count {
                    grid[r][c] = makeTile(face: faces[idx], col: c, row: r)
                    idx += 1
                }
            }
        }

        // Guarantee at least one move exists; reshuffle layout if not.
        var guardCount = 0
        while findHint() == nil && guardCount < 30 {
            reshuffleRemaining()
            guardCount += 1
        }
    }

    /// Mode B: full grid of tiles; a subset of faces become the objective.
    /// Stone obstacles (blocked) break the board into segments and cannot be
    /// chained through — this gives Mode B a distinctly "strategy puzzle" look
    /// and feel that sets it apart from the Link Match grid.
    private func generatePathBoard() {
        let variety = min(6 + level / 2, 9)
        let pool = Array(XYQTileFace.all.shuffled().prefix(variety))

        for r in 0..<rows {
            for c in 0..<cols {
                let f = pool.randomElement()!
                grid[r][c] = makeTile(face: f, col: c, row: r)
            }
        }

        // Scatter immovable stone obstacles (scales gently with level).
        let obstacleCount = min(3 + level / 2, (cols * rows) / 6)
        var placed = 0
        var guardP = 0
        while placed < obstacleCount && guardP < 200 {
            guardP += 1
            let c = Int.random(in: 0..<cols)
            // Keep obstacles off the bottom row so gravity still reads cleanly.
            let r = Int.random(in: 0..<(rows - 1))
            if let t = grid[r][c], t.state == .normal {
                grid[r][c]?.state = .blocked
                placed += 1
            }
        }

        // Objective: clear a target quantity of 1–2 specific faces.
        let objectiveFaces = Array(pool.shuffled().prefix(min(2, pool.count)))
        objectiveFaceSet = Set(objectiveFaces.map { $0.logicName })
        for f in objectiveFaces {
            let onBoard = allTiles.filter { $0.face == f && $0.state != .blocked }.count
            targetFaces[f] = max(3, min(onBoard, 6 + level))
        }
        movesRemaining = 8 + level   // budget scales with objective size
        score = 0
        originalTargetTotal = targetFaces.values.reduce(0, +)

        // Guarantee at least one legal chain exists at the start.
        var guardC = 0
        while !anyValidChainExists() && guardC < 30 {
            shufflePlayableFacesInPlace()
            guardC += 1
        }
    }

    /// Reshuffle only the playable (non-blocked) tile faces into their cells.
    private func shufflePlayableFacesInPlace() {
        var coords: [XYQCoord] = []
        var faces: [XYQTileFace] = []
        for r in 0..<rows {
            for c in 0..<cols {
                if let t = grid[r][c], t.isPlayable {
                    coords.append(XYQCoord(col: c, row: r)); faces.append(t.face)
                }
            }
        }
        faces.shuffle()
        for (i, co) in coords.enumerated() { grid[co.row][co.col]?.face = faces[i] }
    }

    // MARK: - MODE A: Link Match
    func tapLink(at c: XYQCoord) -> XYQMoveResult {
        guard mode == .linkMatch else { return .none }
        guard let t = tile(at: c), t.isPlayable, !t.isObstacle else {
            return .rejected(reason: "Not selectable")
        }

        // Tapping the already-selected tile deselects it.
        if selected.first == c {
            setState(.normal, at: c)
            selected.removeAll()
            return .deselected(c)
        }

        if selected.isEmpty {
            setState(.selected, at: c)
            selected = [c]
            return .selected(c)
        }

        // Second tap: must be a different tile with the SAME face.
        let first = selected[0]
        guard let ft = tile(at: first) else {
            selected.removeAll(); return .none
        }
        guard ft.face == t.face else {
            // Switch selection to the new tile instead.
            setState(.normal, at: first)
            setState(.selected, at: c)
            selected = [c]
            return .selected(c)
        }

        // Same face — is there a legal path?
        if let path = connectionPath(from: first, to: c) {
            clear(at: first); clear(at: c)
            selected.removeAll()
            matchesMade += 1
            comboStreak += 1
            checkLinkEnd()
            return .matched(a: first, b: c, path: path)
        } else {
            comboStreak = 0
            // Keep first selected; report rejection so UI can shake.
            return .rejected(reason: "No clear path")
        }
    }

    private func checkLinkEnd() {
        if remainingTileCount == 0 {
            delegate?.gameDidWin(self)
        } else if findHint() == nil {
            // No moves left but tiles remain → auto-reshuffle (free) so the
            // player is never hard-stuck; classic, fair behaviour.
            reshuffleRemaining()
            if findHint() == nil {
                delegate?.gameDidLose(self, reason: "No possible matches")
            }
        }
    }

    /// Find any legal matchable pair, returning their coords (for the Hint button).
    func findHint() -> (XYQCoord, XYQCoord)? {
        let playable = allTiles.filter { $0.isPlayable }
        var byFace: [XYQTileFace: [XYQCoord]] = [:]
        for t in playable {
            byFace[t.face, default: []].append(XYQCoord(col: t.x, row: t.y))
        }
        for (_, coords) in byFace where coords.count >= 2 {
            for i in 0..<coords.count {
                for j in (i + 1)..<coords.count {
                    if connectionPath(from: coords[i], to: coords[j]) != nil {
                        return (coords[i], coords[j])
                    }
                }
            }
        }
        return nil
    }

    /// Reshuffle the faces of all remaining tiles into their existing cells.
    func reshuffleRemaining() {
        var coords: [XYQCoord] = []
        var faces: [XYQTileFace] = []
        for r in 0..<rows {
            for c in 0..<cols {
                if let t = grid[r][c], !t.isCleared, !t.isObstacle {
                    coords.append(XYQCoord(col: c, row: r))
                    faces.append(t.face)
                }
            }
        }
        faces.shuffle()
        for (i, co) in coords.enumerated() {
            grid[co.row][co.col]?.face = faces[i]
            grid[co.row][co.col]?.state = .normal
        }
        selected.removeAll()
    }

    // MARK: Pathfinding (BFS over the empty-cell graph, with a 1-cell border)
    //
    // Cells are passable if empty. The board is padded by one cell on every
    // side so paths may travel "around" the outside. We track the entry
    // direction per cell and the number of turns taken; a path is legal iff it
    // reaches the target with `turns <= maxTurns`.
    private func connectionPath(from: XYQCoord, to: XYQCoord) -> [XYQCoord]? {
        guard from != to else { return nil }

        // Work in a padded coordinate space: real cell (c,r) -> (c+1, r+1).
        let w = cols + 2
        let h = rows + 2

        func passable(_ pc: Int, _ pr: Int, allowEndpoints: Bool) -> Bool {
            // Border ring is always passable.
            if pc == 0 || pr == 0 || pc == w - 1 || pr == h - 1 { return true }
            let c = pc - 1, r = pr - 1
            let coord = XYQCoord(col: c, row: r)
            if allowEndpoints && (coord == from || coord == to) { return true }
            guard let t = grid[r][c] else { return true }
            return t.isCleared   // cleared cells are empty/passable
        }

        let start = (c: from.col + 1, r: from.row + 1)
        let goal = (c: to.col + 1, r: to.row + 1)

        // State: position + incoming direction (0=none,1=up,2=down,3=left,4=right)
        struct Node { var c: Int; var r: Int; var dir: Int; var turns: Int }
        // visited[r][c][dir] = min turns reached.
        var best = Array(repeating: Array(repeating: [Int](repeating: Int.max, count: 5), count: w), count: h)

        var queue: [Node] = []
        var head = 0
        let startNode = Node(c: start.c, r: start.r, dir: 0, turns: 0)
        queue.append(startNode)
        best[start.r][start.c][0] = 0

        // Track predecessors to reconstruct a (any) path for animation.
        var parent: [String: (Int, Int)] = [:]
        func key(_ c: Int, _ r: Int) -> String { "\(c),\(r)" }

        let dirs = [(0, -1, 1), (0, 1, 2), (-1, 0, 3), (1, 0, 4)] // dx,dy,dirId

        while head < queue.count {
            let node = queue[head]; head += 1
            if node.c == goal.c && node.r == goal.r {
                return reconstruct(parent: parent, start: start, goal: goal)
            }
            for (dx, dy, dId) in dirs {
                let nc = node.c + dx, nr = node.r + dy
                if nc < 0 || nr < 0 || nc >= w || nr >= h { continue }
                let isGoal = (nc == goal.c && nr == goal.r)
                if !passable(nc, nr, allowEndpoints: true) { continue }
                // Non-endpoint, non-border cells must be empty to pass through.
                if !isGoal && !passable(nc, nr, allowEndpoints: false) { continue }
                let addedTurn = (node.dir != 0 && node.dir != dId) ? 1 : 0
                let nturns = node.turns + addedTurn
                if nturns > maxTurns { continue }
                if nturns < best[nr][nc][dId] {
                    best[nr][nc][dId] = nturns
                    parent[key(nc, nr)] = (node.c, node.r)
                    queue.append(Node(c: nc, r: nr, dir: dId, turns: nturns))
                }
            }
        }
        return nil
    }

    private func reconstruct(parent: [String: (Int, Int)], start: (c: Int, r: Int), goal: (c: Int, r: Int)) -> [XYQCoord] {
        func key(_ c: Int, _ r: Int) -> String { "\(c),\(r)" }
        var pts: [XYQCoord] = []
        var cur = goal
        var guardCount = 0
        while guardCount < 10_000 {
            pts.append(XYQCoord(col: cur.c - 1, row: cur.r - 1)) // back to real space (border = -1)
            if cur.c == start.c && cur.r == start.r { break }
            guard let p = parent[key(cur.c, cur.r)] else { break }
            cur = (p.0, p.1)
            guardCount += 1
        }
        return pts.reversed()
    }

    // MARK: - MODE B: Path Strategy
    //
    // The player drags to build a chain of orthogonally-adjacent tiles. A step
    // between two tiles is legal when they are "related":
    //   • same suit, OR
    //   • same value, OR
    //   • consecutive value within the same suit.
    // Confirming clears the whole chain (min length 3), applies gravity, costs
    // one move, and advances the objective.

    func beginPath(at c: XYQCoord) -> XYQMoveResult {
        guard mode == .pathStrategy else { return .none }
        guard let t = tile(at: c), t.isPlayable else { return .rejected(reason: "Empty") }
        plannedPath = [c]
        setState(.selected, at: c)
        return .selected(c)
    }

    /// Returns true if the coord was appended (or path back-tracked to it).
    @discardableResult
    func extendPath(to c: XYQCoord) -> Bool {
        guard mode == .pathStrategy, let last = plannedPath.last else { return false }
        if c == last { return false }

        // Back-track: dragging onto the previous tile pops the head.
        if plannedPath.count >= 2 && c == plannedPath[plannedPath.count - 2] {
            setState(.normal, at: last)
            plannedPath.removeLast()
            return true
        }
        guard !plannedPath.contains(c) else { return false }
        guard isAdjacent(last, c), let a = tile(at: last), let b = tile(at: c),
              a.isPlayable, b.isPlayable, related(a.face, b.face) else { return false }

        plannedPath.append(c)
        setState(.selected, at: c)
        return true
    }

    func cancelPath() {
        for c in plannedPath { setState(.normal, at: c) }
        plannedPath.removeAll()
    }

    func confirmPath() -> XYQMoveResult {
        guard mode == .pathStrategy else { return .none }
        guard plannedPath.count >= minChainLength else {
            cancelPath()
            return .invalidPath(reason: "Chain needs at least \(minChainLength) tiles")
        }
        let cleared = plannedPath
        let gained = plannedChainGain
        for c in cleared {
            if let t = tile(at: c) { advanceObjective(face: t.face) }
            clear(at: c)
        }
        score += gained
        plannedPath.removeAll()
        applyGravity()
        movesRemaining -= 1
        delegate?.gameDidUpdateObjective(self)
        checkPathEnd()
        return .pathExecuted(cleared: cleared, gained: gained)
    }

    private func advanceObjective(face: XYQTileFace) {
        guard let remaining = targetFaces[face], remaining > 0 else { return }
        targetFaces[face] = remaining - 1
    }

    var objectiveComplete: Bool {
        targetFaces.values.allSatisfy { $0 <= 0 }
    }

    private func checkPathEnd() {
        if objectiveComplete {
            delegate?.gameDidWin(self)
        } else if movesRemaining <= 0 {
            delegate?.gameDidLose(self, reason: "Out of moves")
        } else if !anyValidChainExists() {
            delegate?.gameDidLose(self, reason: "No valid chains remain")
        }
    }

    /// Two faces are related for chaining purposes.
    private func related(_ a: XYQTileFace, _ b: XYQTileFace) -> Bool {
        if a.suit == b.suit { return true }            // same suit
        if a.value == b.value { return true }          // same value
        return false
    }

    private func isAdjacent(_ a: XYQCoord, _ b: XYQCoord) -> Bool {
        let dc = abs(a.col - b.col), dr = abs(a.row - b.row)
        return (dc + dr) == 1
    }

    private func anyValidChainExists() -> Bool {
        for r in 0..<rows {
            for c in 0..<cols {
                guard let t = grid[r][c], t.isPlayable else { continue }
                // DFS up to length 3 from this tile.
                if chainDFS(from: XYQCoord(col: c, row: r), visited: [], depth: 1) { return true }
            }
        }
        return false
    }

    private func chainDFS(from c: XYQCoord, visited: [XYQCoord], depth: Int) -> Bool {
        if depth >= 3 { return true }
        var v = visited; v.append(c)
        let neighbours = [XYQCoord(col: c.col + 1, row: c.row),
                          XYQCoord(col: c.col - 1, row: c.row),
                          XYQCoord(col: c.col, row: c.row + 1),
                          XYQCoord(col: c.col, row: c.row - 1)]
        guard let a = tile(at: c) else { return false }
        for n in neighbours where !v.contains(n) {
            if let b = tile(at: n), b.isPlayable, related(a.face, b.face) {
                if chainDFS(from: n, visited: v, depth: depth + 1) { return true }
            }
        }
        return false
    }

    /// Tiles fall to fill cleared cells below them (per column). Blocked stone
    /// obstacles are immovable and split each column into independent segments;
    /// tiles only fall within the segment bounded by stones above/below them.
    private func applyGravity() {
        for c in 0..<cols {
            // Build the list of row ranges (segments) separated by obstacles.
            var segments: [[Int]] = []
            var current: [Int] = []
            for r in 0..<rows {
                if let t = grid[r][c], t.isObstacle {
                    if !current.isEmpty { segments.append(current); current = [] }
                } else {
                    current.append(r)
                }
            }
            if !current.isEmpty { segments.append(current) }

            // Compact live tiles to the bottom of each segment.
            for seg in segments {
                let live = seg.compactMap { grid[$0][c] }.filter { !$0.isCleared }
                // Clear the whole segment first.
                for r in seg { grid[r][c] = nil }
                // Refill from the bottom of the segment upward.
                var idx = seg.count - 1
                for var t in live.reversed() {
                    let r = seg[idx]
                    t.x = c; t.y = r
                    grid[r][c] = t
                    idx -= 1
                }
            }
        }
    }

    // MARK: - Mutators
    private func setState(_ s: XYQTileState, at c: XYQCoord) {
        guard c.row >= 0, c.row < rows, c.col >= 0, c.col < cols else { return }
        grid[c.row][c.col]?.state = s
    }

    private func clear(at c: XYQCoord) {
        guard c.row >= 0, c.row < rows, c.col >= 0, c.col < cols else { return }
        grid[c.row][c.col]?.state = .matched
    }

    // MARK: - Progress helpers
    /// 0...1 completion for the HUD.
    var progress: CGFloat {
        switch mode {
        case .linkMatch:
            let total = cols * rows
            let done = total - remainingTileCount
            return total == 0 ? 0 : CGFloat(done) / CGFloat(total)
        case .pathStrategy:
            let totalTargets = targetFaces.values.map { max($0, 0) }.reduce(0, +)
            let originalTargets = originalTargetTotal
            guard originalTargets > 0 else { return 0 }
            return CGFloat(originalTargets - totalTargets) / CGFloat(originalTargets)
        }
    }

    private var originalTargetTotal: Int = 0
}
