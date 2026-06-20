//
//  XYQAssetManager.swift
//  Mahjong Twin Realms
//
//  Central place for: the premium-dark theme palette, image assets, haptics,
//  light persistence, and — most importantly — the REAL Mahjong tile renderer.
//
//  Tile rendering is a hybrid per the design doc:
//    Layer 1: tile_base.png  (ivory/jade ceramic base image)
//    Layer 2: the suit symbol, drawn with CoreGraphics in a traditional ink
//             style (bamboo sticks / dot circles / 萬 characters).
//  There are NO pre-rendered symbol images anywhere in the project.
//

import UIKit

// MARK: - Theme
enum XYQTheme {
    // Premium Dark AAA palette
    static let background     = UIColor(red: 0.07, green: 0.08, blue: 0.09, alpha: 1.0)
    static let backgroundDeep = UIColor(red: 0.04, green: 0.045, blue: 0.05, alpha: 1.0)
    static let surface        = UIColor(red: 0.12, green: 0.13, blue: 0.145, alpha: 1.0)
    static let surfaceRaised  = UIColor(red: 0.16, green: 0.17, blue: 0.19, alpha: 1.0)
    static let stroke         = UIColor(white: 1.0, alpha: 0.08)

    static let jade           = UIColor(red: 0.18, green: 0.62, blue: 0.50, alpha: 1.0)
    static let jadeSoft       = UIColor(red: 0.30, green: 0.74, blue: 0.62, alpha: 1.0)
    static let gold           = UIColor(red: 0.82, green: 0.69, blue: 0.42, alpha: 1.0)
    static let goldSoft       = UIColor(red: 0.92, green: 0.80, blue: 0.55, alpha: 1.0)

    static let textPrimary    = UIColor(white: 0.96, alpha: 1.0)
    static let textSecondary  = UIColor(white: 0.66, alpha: 1.0)
    static let textMuted       = UIColor(white: 0.42, alpha: 1.0)

    static let danger         = UIColor(red: 0.78, green: 0.30, blue: 0.28, alpha: 1.0)

    static func title(_ size: CGFloat) -> UIFont {
        UIFont.systemFont(ofSize: size, weight: .bold)
    }
    static func body(_ size: CGFloat) -> UIFont {
        UIFont.systemFont(ofSize: size, weight: .medium)
    }
    static func mono(_ size: CGFloat) -> UIFont {
        UIFont.monospacedDigitSystemFont(ofSize: size, weight: .semibold)
    }
}

// MARK: - Persistence keys
enum XYQStore {
    private static let d = UserDefaults.standard

    static var coins: Int {
        get { d.object(forKey: "xyq_coins") == nil ? 250 : d.integer(forKey: "xyq_coins") }
        set { d.set(newValue, forKey: "xyq_coins") }
    }
    static func highestLevel(mode: XYQMode) -> Int {
        let k = "xyq_level_\(mode.rawValue)"
        return max(1, d.integer(forKey: k))
    }
    static func setHighestLevel(_ lvl: Int, mode: XYQMode) {
        let k = "xyq_level_\(mode.rawValue)"
        if lvl > d.integer(forKey: k) { d.set(lvl, forKey: k) }
    }
    static func stars(level: Int, mode: XYQMode) -> Int {
        d.integer(forKey: "xyq_stars_\(mode.rawValue)_\(level)")
    }
    static func setStars(_ s: Int, level: Int, mode: XYQMode) {
        let k = "xyq_stars_\(mode.rawValue)_\(level)"
        if s > d.integer(forKey: k) { d.set(s, forKey: k) }
    }
    static var totalStars: Int {
        var sum = 0
        for m in [XYQMode.linkMatch, .pathStrategy] {
            for lvl in 1...60 { sum += d.integer(forKey: "xyq_stars_\(m.rawValue)_\(lvl)") }
        }
        return sum
    }
    static var soundOn: Bool {
        get { d.object(forKey: "xyq_sound") == nil ? true : d.bool(forKey: "xyq_sound") }
        set { d.set(newValue, forKey: "xyq_sound") }
    }
    static var hapticsOn: Bool {
        get { d.object(forKey: "xyq_haptics") == nil ? true : d.bool(forKey: "xyq_haptics") }
        set { d.set(newValue, forKey: "xyq_haptics") }
    }
    /// Faces the player has discovered (for the Collection screen).
    static func discover(_ face: XYQTileFace) {
        var set = Set(discoveredFaces)
        set.insert(face.logicName)
        d.set(Array(set), forKey: "xyq_discovered")
    }
    static var discoveredFaces: [String] {
        (d.array(forKey: "xyq_discovered") as? [String]) ?? []
    }
}

// MARK: - Haptics
enum XYQHaptics {
    static func tap() {
        guard XYQStore.hapticsOn else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    static func success() {
        guard XYQStore.hapticsOn else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func warning() {
        guard XYQStore.hapticsOn else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
    static func soft() {
        guard XYQStore.hapticsOn else { return }
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
    }
}

// MARK: - Asset & tile renderer
final class XYQAssetManager {

    static let shared = XYQAssetManager()
    private init() {}

    private var tileCache: [String: UIImage] = [:]

    // Background helpers ----------------------------------------------------
    func menuBackground() -> UIImage? { UIImage(named: "menu_bg") }
    func boardBackground() -> UIImage? { UIImage(named: "board_bg") }
    private func baseTileImage() -> UIImage? { UIImage(named: "tile_base") }

    /// Returns a complete tile image (base + drawn symbol) at the given point
    /// size, cached by face+size+scale. Pass `selected` for a subtle highlight.
    func tileImage(for face: XYQTileFace, size: CGSize) -> UIImage {
        let scale = UIScreen.main.scale
        let key = "\(face.logicName)_\(Int(size.width))x\(Int(size.height))@\(scale)"
        if let cached = tileCache[key] { return cached }

        let renderer = UIGraphicsImageRenderer(size: size, format: {
            let f = UIGraphicsImageRendererFormat.default()
            f.scale = scale
            f.opaque = false
            return f
        }())

        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: size)

            drawCeramicBase(in: rect, cg: cg)
            drawSymbol(face: face, in: rect.insetBy(dx: size.width * 0.14, dy: size.height * 0.14), cg: cg)
            drawCornerIndex(face: face, in: rect, cg: cg)
            drawTileEdgeShine(in: rect, cg: cg)
        }
        tileCache[key] = img
        return img
    }

    // MARK: Ceramic base
    private func drawCeramicBase(in rect: CGRect, cg: CGContext) {
        let radius = rect.width * 0.18
        let path = UIBezierPath(roundedRect: rect.insetBy(dx: rect.width * 0.03, dy: rect.height * 0.03),
                                cornerRadius: radius)
        cg.saveGState()
        path.addClip()

        if let base = baseTileImage(), let cgBase = base.cgImage {
            // Draw provided ceramic texture, aspect-fill.
            cg.draw(cgBase, in: rect)
            // Warm ivory tint overlay to unify look on any source art.
            cg.setFillColor(UIColor(red: 0.97, green: 0.96, blue: 0.90, alpha: 0.10).cgColor)
            cg.fill(rect)
        } else {
            // Fallback: procedural ivory gradient if the asset is missing.
            let colors = [UIColor(red: 0.98, green: 0.97, blue: 0.92, alpha: 1).cgColor,
                          UIColor(red: 0.90, green: 0.89, blue: 0.82, alpha: 1).cgColor] as CFArray
            let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
            cg.drawLinearGradient(grad, start: CGPoint(x: rect.minX, y: rect.minY),
                                  end: CGPoint(x: rect.maxX, y: rect.maxY), options: [])
        }

        // Top inner sheen (light from top).
        let sheen = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                               colors: [UIColor(white: 1, alpha: 0.35).cgColor,
                                        UIColor(white: 1, alpha: 0.0).cgColor] as CFArray,
                               locations: [0, 1])!
        cg.drawLinearGradient(sheen, start: CGPoint(x: rect.midX, y: rect.minY),
                              end: CGPoint(x: rect.midX, y: rect.midY), options: [])
        cg.restoreGState()

        // Soft jade rim stroke.
        cg.setLineWidth(max(1, rect.width * 0.02))
        cg.setStrokeColor(UIColor(red: 0.62, green: 0.66, blue: 0.60, alpha: 0.55).cgColor)
        path.lineWidth = max(1, rect.width * 0.02)
        path.stroke()
    }

    // MARK: Edge shine (bottom shadow lip for 3D ceramic feel)
    private func drawTileEdgeShine(in rect: CGRect, cg: CGContext) {
        let lip = UIBezierPath(roundedRect: rect.insetBy(dx: rect.width * 0.03, dy: rect.height * 0.03),
                               cornerRadius: rect.width * 0.18)
        cg.saveGState()
        lip.addClip()
        let shadow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                colors: [UIColor(white: 0, alpha: 0.0).cgColor,
                                         UIColor(red: 0.55, green: 0.53, blue: 0.45, alpha: 0.28).cgColor] as CFArray,
                                locations: [0.78, 1])!
        cg.drawLinearGradient(shadow, start: CGPoint(x: rect.midX, y: rect.midY),
                              end: CGPoint(x: rect.midX, y: rect.maxY), options: [])
        cg.restoreGState()
    }

    // MARK: Symbol dispatch
    private func drawSymbol(face: XYQTileFace, in rect: CGRect, cg: CGContext) {
        switch face.suit {
        case .bamboo: drawBamboo(value: face.value, in: rect, cg: cg)
        case .circle: drawCircles(value: face.value, in: rect, cg: cg)
        case .wan:    drawWan(value: face.value, in: rect, cg: cg)
        }
    }

    // Traditional ink colours
    private let inkGreen = UIColor(red: 0.13, green: 0.45, blue: 0.27, alpha: 1.0)
    private let inkRed   = UIColor(red: 0.72, green: 0.18, blue: 0.16, alpha: 1.0)
    private let inkBlue  = UIColor(red: 0.13, green: 0.26, blue: 0.42, alpha: 1.0)

    // MARK: 條 Bamboo — vertical bamboo sticks, 1..9 laid out traditionally
    private func drawBamboo(value: Int, in rect: CGRect, cg: CGContext) {
        // "1 bamboo" is traditionally a bird; we render a stylised single
        // bamboo with leaves to stay readable yet authentic.
        let positions = bambooLayout(for: value, in: rect)
        for (i, p) in positions.enumerated() {
            // Tile 1 bamboo and the centre stick of odd layouts use red accents,
            // matching classic sets; others green.
            let useRed = (value == 1) || (value == 5 && i == positions.count / 2)
            drawBambooStick(at: p.center, height: p.height, width: p.width,
                            color: useRed ? inkRed : inkGreen, cg: cg, ornate: value == 1)
        }
    }

    private struct BambooSlot { let center: CGPoint; let height: CGFloat; let width: CGFloat }

    private func bambooLayout(for value: Int, in rect: CGRect) -> [BambooSlot] {
        let stickH = rect.height / 3.4
        let stickW = rect.width / 7.0
        func slot(_ fx: CGFloat, _ fy: CGFloat) -> BambooSlot {
            BambooSlot(center: CGPoint(x: rect.minX + rect.width * fx,
                                       y: rect.minY + rect.height * fy),
                       height: stickH, width: stickW)
        }
        switch value {
        case 1:  return [BambooSlot(center: CGPoint(x: rect.midX, y: rect.midY),
                                    height: rect.height * 0.7, width: stickW * 1.4)]
        case 2:  return [slot(0.5, 0.28), slot(0.5, 0.72)]
        case 3:  return [slot(0.5, 0.2), slot(0.32, 0.72), slot(0.68, 0.72)]
        case 4:  return [slot(0.3, 0.28), slot(0.7, 0.28), slot(0.3, 0.72), slot(0.7, 0.72)]
        case 5:  return [slot(0.28, 0.26), slot(0.72, 0.26), slot(0.5, 0.5),
                         slot(0.28, 0.74), slot(0.72, 0.74)]
        case 6:  return [slot(0.28, 0.26), slot(0.5, 0.26), slot(0.72, 0.26),
                         slot(0.28, 0.74), slot(0.5, 0.74), slot(0.72, 0.74)]
        case 7:  return [slot(0.5, 0.18),
                         slot(0.28, 0.5), slot(0.5, 0.5), slot(0.72, 0.5),
                         slot(0.28, 0.82), slot(0.5, 0.82), slot(0.72, 0.82)]
        case 8:  return [slot(0.3, 0.2), slot(0.5, 0.2), slot(0.7, 0.2),
                         slot(0.3, 0.5), slot(0.7, 0.5),
                         slot(0.3, 0.8), slot(0.5, 0.8), slot(0.7, 0.8)]
        default: // 9
            return (0..<9).map { i in
                let row = i / 3, col = i % 3
                return slot(0.28 + CGFloat(col) * 0.22, 0.22 + CGFloat(row) * 0.28)
            }
        }
    }

    private func drawBambooStick(at center: CGPoint, height: CGFloat, width: CGFloat,
                                 color: UIColor, cg: CGContext, ornate: Bool) {
        let rect = CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
        cg.saveGState()
        // Stick body with a node in the middle.
        let body = UIBezierPath(roundedRect: rect, cornerRadius: width / 2)
        color.setFill(); body.fill()
        // Lighter inner highlight.
        cg.setFillColor(UIColor(white: 1, alpha: 0.28).cgColor)
        let hi = UIBezierPath(roundedRect: rect.insetBy(dx: width * 0.32, dy: height * 0.12), cornerRadius: width / 4)
        hi.fill()
        // Node band.
        cg.setStrokeColor(color.withAlphaComponent(0.9).cgColor)
        cg.setLineWidth(max(1, width * 0.18))
        cg.move(to: CGPoint(x: rect.minX, y: center.y))
        cg.addLine(to: CGPoint(x: rect.maxX, y: center.y))
        cg.strokePath()
        if ornate {
            // Decorative leaves for the single "1 bamboo".
            color.setFill()
            for sign in [-1.0, 1.0] {
                let leaf = UIBezierPath()
                let topY = rect.minY
                leaf.move(to: CGPoint(x: center.x, y: topY))
                leaf.addQuadCurve(to: CGPoint(x: center.x + CGFloat(sign) * width * 1.4, y: topY - height * 0.18),
                                  controlPoint: CGPoint(x: center.x + CGFloat(sign) * width, y: topY + height * 0.05))
                leaf.addQuadCurve(to: CGPoint(x: center.x, y: topY),
                                  controlPoint: CGPoint(x: center.x + CGFloat(sign) * width * 0.4, y: topY + height * 0.02))
                leaf.fill()
            }
        }
        cg.restoreGState()
    }

    // MARK: 筒 Circles — coin-like concentric dots in traditional layouts
    private func drawCircles(value: Int, in rect: CGRect, cg: CGContext) {
        let positions = circleLayout(for: value, in: rect)
        let dotD = circleDotDiameter(for: value, in: rect)
        for (i, p) in positions.enumerated() {
            // Authentic dot sets alternate blue/green/red rings; pick by index
            // so each tile reads as a coherent traditional pattern.
            let palette: [UIColor]
            switch (value, i) {
            case (1, _):           palette = [inkRed, inkGreen, inkBlue]
            case (_, _) where i % 3 == 0: palette = [inkBlue, inkGreen]
            case (_, _) where i % 3 == 1: palette = [inkGreen, inkRed]
            default:               palette = [inkRed, inkBlue]
            }
            drawCoinDot(at: p, diameter: dotD, rings: palette, cg: cg)
        }
    }

    private func circleDotDiameter(for value: Int, in rect: CGRect) -> CGFloat {
        switch value {
        case 1: return rect.width * 0.5
        case 2, 3: return rect.width * 0.3
        default: return rect.width * 0.26
        }
    }

    private func circleLayout(for value: Int, in rect: CGRect) -> [CGPoint] {
        func p(_ fx: CGFloat, _ fy: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * fx, y: rect.minY + rect.height * fy)
        }
        switch value {
        case 1: return [p(0.5, 0.5)]
        case 2: return [p(0.5, 0.28), p(0.5, 0.72)]
        case 3: return [p(0.26, 0.24), p(0.5, 0.5), p(0.74, 0.76)]
        case 4: return [p(0.3, 0.3), p(0.7, 0.3), p(0.3, 0.7), p(0.7, 0.7)]
        case 5: return [p(0.28, 0.28), p(0.72, 0.28), p(0.5, 0.5), p(0.28, 0.72), p(0.72, 0.72)]
        case 6: return [p(0.3, 0.26), p(0.7, 0.26), p(0.3, 0.5), p(0.7, 0.5), p(0.3, 0.74), p(0.7, 0.74)]
        case 7: return [p(0.3, 0.22), p(0.7, 0.22), p(0.3, 0.45), p(0.7, 0.45),
                        p(0.5, 0.62), p(0.3, 0.8), p(0.7, 0.8)]
        case 8: return [p(0.3, 0.2), p(0.7, 0.2), p(0.3, 0.4), p(0.7, 0.4),
                        p(0.3, 0.6), p(0.7, 0.6), p(0.3, 0.8), p(0.7, 0.8)]
        default: // 9 — 3x3 grid
            return (0..<9).map { i in p(0.28 + CGFloat(i % 3) * 0.22, 0.24 + CGFloat(i / 3) * 0.26) }
        }
    }

    private func drawCoinDot(at center: CGPoint, diameter: CGFloat, rings: [UIColor], cg: CGContext) {
        let n = max(rings.count, 1)
        for (idx, color) in rings.enumerated() {
            let d = diameter * (1.0 - CGFloat(idx) / CGFloat(n + 1))
            let r = CGRect(x: center.x - d / 2, y: center.y - d / 2, width: d, height: d)
            color.setFill()
            cg.fillEllipse(in: r)
            // inner negative space
            let inner = d * 0.62
            let ir = CGRect(x: center.x - inner / 2, y: center.y - inner / 2, width: inner, height: inner)
            UIColor(red: 0.97, green: 0.96, blue: 0.90, alpha: 1).setFill()
            cg.fillEllipse(in: ir)
        }
        // central pip
        let pip = diameter * 0.16
        rings.first?.withAlphaComponent(0.9).setFill()
        cg.fillEllipse(in: CGRect(x: center.x - pip / 2, y: center.y - pip / 2, width: pip, height: pip))
        // top highlight
        UIColor(white: 1, alpha: 0.4).setFill()
        let hl = diameter * 0.18
        cg.fillEllipse(in: CGRect(x: center.x - diameter * 0.22, y: center.y - diameter * 0.26, width: hl, height: hl))
    }

    // MARK: 萬 Characters — number + 萬 ideograph in ink typography
    private let chineseNumerals = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]

    private func drawWan(value: Int, in rect: CGRect, cg: CGContext) {
        // Top half: the value as a Chinese numeral (red ink).
        // Bottom half: 萬 (blue/black ink). This is the standard wan layout.
        let topRect = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height * 0.46)
        let botRect = CGRect(x: rect.minX, y: rect.midY - rect.height * 0.04,
                             width: rect.width, height: rect.height * 0.56)

        let numeral = chineseNumerals[value]
        drawInkGlyph(numeral, in: topRect, color: inkRed, weight: .bold, fillRatio: 0.92)
        drawInkGlyph("萬", in: botRect, color: inkBlue, weight: .bold, fillRatio: 0.96)
    }

    private func drawInkGlyph(_ s: String, in rect: CGRect, color: UIColor, weight: UIFont.Weight, fillRatio: CGFloat) {
        // Size the font so the glyph fills the target rect height.
        var fontSize = rect.height * fillRatio
        var font = UIFont.systemFont(ofSize: fontSize, weight: weight)
        var attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        var size = (s as NSString).size(withAttributes: attrs)
        // Shrink to fit width if needed.
        if size.width > rect.width {
            fontSize *= rect.width / size.width
            font = UIFont.systemFont(ofSize: fontSize, weight: weight)
            attrs[.font] = font
            size = (s as NSString).size(withAttributes: attrs)
        }
        let origin = CGPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2)
        (s as NSString).draw(at: origin, withAttributes: attrs)
    }

    // MARK: Corner index (small suit-colored number, modern-readable)
    private func drawCornerIndex(face: XYQTileFace, in rect: CGRect, cg: CGContext) {
        let color: UIColor
        switch face.suit {
        case .bamboo: color = inkGreen
        case .circle: color = inkBlue
        case .wan:    color = inkRed
        }
        let s = "\(face.value)"
        let fontSize = rect.height * 0.16
        let font = UIFont.systemFont(ofSize: fontSize, weight: .heavy)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color.withAlphaComponent(0.85)]
        let size = (s as NSString).size(withAttributes: attrs)
        let inset = rect.width * 0.08
        (s as NSString).draw(at: CGPoint(x: rect.minX + inset, y: rect.minY + inset * 0.6), withAttributes: attrs)
        _ = size
    }

    /// A dark slate stone obstacle (Mode B). Immovable block that cannot be
    /// chained through — visually distinct from playable ceramic tiles.
    func obstacleImage(size: CGSize) -> UIImage {
        let scale = UIScreen.main.scale
        let key = "obstacle_\(Int(size.width))x\(Int(size.height))@\(scale)"
        if let cached = tileCache[key] { return cached }

        let renderer = UIGraphicsImageRenderer(size: size, format: {
            let f = UIGraphicsImageRendererFormat.default()
            f.scale = scale; f.opaque = false
            return f
        }())
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: size.width * 0.04, dy: size.height * 0.04)
            let radius = rect.width * 0.16
            let path = UIBezierPath(roundedRect: rect, cornerRadius: radius)
            cg.saveGState()
            path.addClip()
            // Slate gradient body.
            let colors = [UIColor(red: 0.26, green: 0.28, blue: 0.32, alpha: 1).cgColor,
                          UIColor(red: 0.15, green: 0.16, blue: 0.19, alpha: 1).cgColor] as CFArray
            let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
            cg.drawLinearGradient(grad, start: CGPoint(x: rect.minX, y: rect.minY),
                                  end: CGPoint(x: rect.maxX, y: rect.maxY), options: [])
            // Cracked-stone facets.
            cg.setStrokeColor(UIColor(white: 0, alpha: 0.35).cgColor)
            cg.setLineWidth(max(1, rect.width * 0.02))
            cg.move(to: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.18))
            cg.addLine(to: CGPoint(x: rect.minX + rect.width * 0.32, y: rect.midY))
            cg.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - rect.height * 0.2))
            cg.move(to: CGPoint(x: rect.maxX - rect.width * 0.18, y: rect.minY + rect.height * 0.3))
            cg.addLine(to: CGPoint(x: rect.midX + rect.width * 0.05, y: rect.midY))
            cg.strokePath()
            // Top sheen.
            let sheen = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                   colors: [UIColor(white: 1, alpha: 0.16).cgColor,
                                            UIColor(white: 1, alpha: 0).cgColor] as CFArray,
                                   locations: [0, 1])!
            cg.drawLinearGradient(sheen, start: CGPoint(x: rect.midX, y: rect.minY),
                                  end: CGPoint(x: rect.midX, y: rect.midY), options: [])
            cg.restoreGState()
            // Rim.
            cg.setStrokeColor(UIColor(white: 0, alpha: 0.5).cgColor)
            path.lineWidth = max(1, rect.width * 0.025)
            path.stroke()
        }
        tileCache[key] = img
        return img
    }

    /// Clear cache on memory pressure.
    func purgeCache() { tileCache.removeAll() }
}
