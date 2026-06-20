//
//  XYQTile.swift
//  Mahjong Twin Realms
//
//  Real Mahjong tile model. The visual is a hybrid:
//  tile_base.png ceramic base + a code-drawn symbol (see XYQAssetManager).
//

import Foundation

/// The three classic Mahjong suits used for gameplay logic.
enum XYQSuit: String, Codable, CaseIterable {
    case bamboo   // 条子
    case circle   // 筒子
    case wan      // 萬子
}

/// Identity of a tile face. Two tiles "match" when their faces are equal.
struct XYQTileFace: Equatable, Hashable, Codable {
    let suit: XYQSuit
    let value: Int   // 1...9

    /// Stable logic name, e.g. "bamboo_1", "circle_9", "wan_5".
    var logicName: String { "\(suit.rawValue)_\(value)" }

    static let all: [XYQTileFace] = XYQSuit.allCases.flatMap { suit in
        (1...9).map { XYQTileFace(suit: suit, value: $0) }
    }
}

/// Lifecycle state of a tile on the board.
enum XYQTileState: Int, Codable {
    case normal = 0    // playable
    case selected = 1  // currently picked by the player
    case matched = 2   // cleared / removed
    case blocked = 3   // immovable obstacle (cannot be matched, blocks paths)
    case locked = 4    // frozen until a neighbour clears (Mode B objective tiles)
}

/// One tile occupying a grid cell.
struct XYQTile: Equatable, Codable {
    var id: Int
    var face: XYQTileFace
    var x: Int            // column
    var y: Int            // row
    var state: XYQTileState
    var zIndex: Int

    /// Convenience accessor matching the design doc's `type` string.
    var type: String { face.logicName }

    var isPlayable: Bool { state == .normal || state == .selected }
    var isCleared: Bool { state == .matched }
    var isObstacle: Bool { state == .blocked }
}
