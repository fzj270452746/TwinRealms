//
//  XYQUIKit.swift
//  Mahjong Twin Realms
//
//  Reusable premium-dark UI components shared across screens, plus a base
//  view controller that lays down the cinematic background and a top bar.
//

import UIKit

// MARK: - Gradient background view
final class XYQBackgroundView: UIView {
    private let imageView = UIImageView()
    private let vignette = CAGradientLayer()
    private let glow = CAGradientLayer()

    init(image: UIImage?) {
        super.init(frame: .zero)
        backgroundColor = XYQTheme.backgroundDeep
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.image = image
        addSubview(imageView)

        // Subtle jade glow accent from top.
        glow.colors = [XYQTheme.jade.withAlphaComponent(0.18).cgColor,
                       UIColor.clear.cgColor]
        glow.startPoint = CGPoint(x: 0.5, y: 0)
        glow.endPoint = CGPoint(x: 0.5, y: 0.5)
        layer.addSublayer(glow)

        // Dark vignette to focus the centre.
        vignette.colors = [UIColor.clear.cgColor,
                           UIColor.black.withAlphaComponent(0.55).cgColor]
        vignette.startPoint = CGPoint(x: 0.5, y: 0.4)
        vignette.endPoint = CGPoint(x: 0.5, y: 1.0)
        layer.addSublayer(vignette)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        imageView.frame = bounds
        glow.frame = bounds
        vignette.frame = bounds
    }
}

// MARK: - Premium button
final class XYQButton: UIControl {
    enum Style { case primary, secondary, ghost, gold }

    private let titleLabel = UILabel()
    private let bg = CAGradientLayer()
    private let style: Style

    init(title: String, style: Style = .primary) {
        self.style = style
        super.init(frame: .zero)
        layer.cornerRadius = 16
        layer.cornerCurve = .continuous
        layer.insertSublayer(bg, at: 0)

        titleLabel.text = title
        titleLabel.font = XYQTheme.title(17)
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            titleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 12),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 54)
        ])

        applyStyle()
    }
    required init?(coder: NSCoder) { fatalError() }

    func setTitle(_ t: String) { titleLabel.text = t }

    private func applyStyle() {
        bg.cornerRadius = 16
        switch style {
        case .primary:
            bg.colors = [XYQTheme.jadeSoft.cgColor, XYQTheme.jade.cgColor]
            titleLabel.textColor = .white
            layer.borderWidth = 1
            layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
        case .gold:
            bg.colors = [XYQTheme.goldSoft.cgColor, XYQTheme.gold.cgColor]
            titleLabel.textColor = UIColor(white: 0.12, alpha: 1)
        case .secondary:
            bg.colors = [XYQTheme.surfaceRaised.cgColor, XYQTheme.surface.cgColor]
            titleLabel.textColor = XYQTheme.textPrimary
            layer.borderWidth = 1
            layer.borderColor = XYQTheme.stroke.cgColor
        case .ghost:
            bg.colors = [UIColor.clear.cgColor, UIColor.clear.cgColor]
            titleLabel.textColor = XYQTheme.textSecondary
            layer.borderWidth = 1
            layer.borderColor = XYQTheme.stroke.cgColor
        }
        bg.startPoint = CGPoint(x: 0, y: 0)
        bg.endPoint = CGPoint(x: 0, y: 1)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        bg.frame = bounds
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.12) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.96, y: 0.96) : .identity
                self.alpha = self.isHighlighted ? 0.9 : 1.0
            }
        }
    }

    override var isEnabled: Bool {
        didSet {
            UIView.animate(withDuration: 0.15) {
                self.alpha = self.isEnabled ? 1.0 : 0.4
            }
        }
    }
}

// MARK: - Card / panel
final class XYQPanel: UIView {
    init() {
        super.init(frame: .zero)
        backgroundColor = XYQTheme.surface.withAlphaComponent(0.92)
        layer.cornerRadius = 22
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = XYQTheme.stroke.cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.35
        layer.shadowRadius = 18
        layer.shadowOffset = CGSize(width: 0, height: 8)
    }
    required init?(coder: NSCoder) { fatalError() }
}

// MARK: - Top bar with back + coins
final class XYQTopBar: UIView {
    let backButton = XYQIconButton(system: "chevron.left")
    private let titleLabel = UILabel()
    private let coinChip = XYQCoinChip()

    var onBack: (() -> Void)?
    var showsCoins: Bool = false { didSet { coinChip.isHidden = !showsCoins } }

    init(title: String) {
        super.init(frame: .zero)
        titleLabel.text = title
        titleLabel.font = XYQTheme.title(20)
        titleLabel.textColor = XYQTheme.textPrimary
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        backButton.translatesAutoresizingMaskIntoConstraints = false
        coinChip.translatesAutoresizingMaskIntoConstraints = false
        coinChip.isHidden = true

        addSubview(backButton); addSubview(titleLabel); addSubview(coinChip)
        NSLayoutConstraint.activate([
            backButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            backButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            backButton.widthAnchor.constraint(equalToConstant: 44),
            backButton.heightAnchor.constraint(equalToConstant: 44),

            titleLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: centerYAnchor),

            coinChip.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            coinChip.centerYAnchor.constraint(equalTo: centerYAnchor),
            coinChip.heightAnchor.constraint(equalToConstant: 36),
        ])
        backButton.onTap = { [weak self] in self?.onBack?() }
    }
    required init?(coder: NSCoder) { fatalError() }

    func setTitle(_ t: String) { titleLabel.text = t }
    func refreshCoins() { coinChip.setCoins(XYQStore.coins) }
}

// MARK: - Icon button (SF Symbol on a soft circle)
final class XYQIconButton: UIControl {
    private let imageView = UIImageView()
    var onTap: (() -> Void)?

    init(system name: String) {
        super.init(frame: .zero)
        backgroundColor = XYQTheme.surfaceRaised.withAlphaComponent(0.9)
        layer.cornerRadius = 22
        layer.borderWidth = 1
        layer.borderColor = XYQTheme.stroke.cgColor
        let cfg = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        imageView.image = UIImage(systemName: name, withConfiguration: cfg)
        imageView.tintColor = XYQTheme.textPrimary
        imageView.contentMode = .center
        imageView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(imageView)
        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc private func tapped() { XYQHaptics.tap(); onTap?() }
    func setSymbol(_ name: String) {
        let cfg = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        imageView.image = UIImage(systemName: name, withConfiguration: cfg)
    }
    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.7 : 1.0 }
    }
}

// MARK: - Coin chip
final class XYQCoinChip: UIView {
    private let label = UILabel()
    init() {
        super.init(frame: .zero)
        backgroundColor = XYQTheme.surfaceRaised.withAlphaComponent(0.95)
        layer.cornerRadius = 18
        layer.borderWidth = 1
        layer.borderColor = XYQTheme.gold.withAlphaComponent(0.4).cgColor

        let coin = UIImageView(image: UIImage(systemName: "circle.hexagongrid.fill"))
        coin.tintColor = XYQTheme.gold
        coin.translatesAutoresizingMaskIntoConstraints = false
        coin.contentMode = .scaleAspectFit

        label.font = XYQTheme.mono(15)
        label.textColor = XYQTheme.goldSoft
        label.translatesAutoresizingMaskIntoConstraints = false

        addSubview(coin); addSubview(label)
        NSLayoutConstraint.activate([
            coin.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            coin.centerYAnchor.constraint(equalTo: centerYAnchor),
            coin.widthAnchor.constraint(equalToConstant: 18),
            coin.heightAnchor.constraint(equalToConstant: 18),
            label.leadingAnchor.constraint(equalTo: coin.trailingAnchor, constant: 6),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        setCoins(XYQStore.coins)
    }
    required init?(coder: NSCoder) { fatalError() }
    func setCoins(_ n: Int) { label.text = "\(n)" }
}

// MARK: - Star row
final class XYQStarRow: UIView {
    private var stars: [UIImageView] = []
    init(count: Int = 3, size: CGFloat = 18) {
        super.init(frame: .zero)
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 3
        stack.translatesAutoresizingMaskIntoConstraints = false
        for _ in 0..<count {
            let iv = UIImageView(image: UIImage(systemName: "star.fill"))
            iv.tintColor = XYQTheme.textMuted
            iv.contentMode = .scaleAspectFit
            iv.widthAnchor.constraint(equalToConstant: size).isActive = true
            iv.heightAnchor.constraint(equalToConstant: size).isActive = true
            stars.append(iv)
            stack.addArrangedSubview(iv)
        }
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
    func setFilled(_ n: Int) {
        for (i, s) in stars.enumerated() {
            s.tintColor = i < n ? XYQTheme.gold : XYQTheme.textMuted
        }
    }
}

// MARK: - Base view controller
class XYQBaseViewController: UIViewController {
    let backgroundView: XYQBackgroundView

    init(backgroundImageName: String? = "menu_bg") {
        let img = backgroundImageName.flatMap { UIImage(named: $0) }
        backgroundView = XYQBackgroundView(image: img)
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = XYQTheme.background
        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backgroundView)
        NSLayoutConstraint.activate([
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    deinit {}
    
    /// True on regular-width (iPad) for scaling decisions.
    var isPad: Bool { traitCollection.horizontalSizeClass == .regular }
}
