//
//  XYQShopViewController.swift
//  Mahjong Twin Realms
//
//  Spend earned coins on cosmetic tile-back themes and consumable boosts.
//  No real-money IAP, no gambling — purely the in-game earned currency.
//

import UIKit

final class XYQShopViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?
    private let topBar = XYQTopBar(title: "Shop")

    private struct Item {
        let id: String
        let name: String
        let detail: String
        let cost: Int
        let icon: String
        let consumable: Bool
    }

    private let items: [Item] = [
        Item(id: "boost_hint5", name: "Hint Pack ×5", detail: "Reveal a valid move when stuck.", cost: 40, icon: "lightbulb.fill", consumable: true),
        Item(id: "boost_shuffle5", name: "Shuffle Pack ×5", detail: "Rearrange remaining tiles instantly.", cost: 50, icon: "shuffle", consumable: true),
        Item(id: "theme_jade", name: "Jade Table Theme", detail: "A deep jade felt board background.", cost: 120, icon: "square.grid.3x3.fill", consumable: false),
        Item(id: "theme_gold", name: "Imperial Gold Theme", detail: "Warm gilded accents across the board.", cost: 200, icon: "crown.fill", consumable: false),
    ]

    init() { super.init(backgroundImageName: "menu_bg") }
    required init?(coder: NSCoder) { fatalError() }

    private let coinChip = XYQCoinChip()

    override func viewDidLoad() {
        super.viewDidLoad()
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.showsCoins = true
        topBar.refreshCoins()
        topBar.onBack = { [weak self] in self?.coordinator?.pop() }
        view.addSubview(topBar)

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.showsVerticalScrollIndicator = false
        view.addSubview(scroll)

        let stack = UIStackView()
        stack.axis = .vertical; stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        for item in items { stack.addArrangedSubview(makeItemRow(item)) }

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 56),

            scroll.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 12),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.centerXAnchor.constraint(equalTo: scroll.frameLayoutGuide.centerXAnchor),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, multiplier: isPad ? 0.66 : 0.9),
        ])
    }

    private func makeItemRow(_ item: Item) -> XYQPanel {
        let panel = XYQPanel()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.heightAnchor.constraint(equalToConstant: 86).isActive = true

        let iconWrap = UIView()
        iconWrap.backgroundColor = XYQTheme.surfaceRaised
        iconWrap.layer.cornerRadius = 14
        iconWrap.translatesAutoresizingMaskIntoConstraints = false
        let icon = UIImageView(image: UIImage(systemName: item.icon))
        icon.tintColor = item.consumable ? XYQTheme.jadeSoft : XYQTheme.goldSoft
        icon.contentMode = .center
        icon.translatesAutoresizingMaskIntoConstraints = false
        iconWrap.addSubview(icon)

        let nameL = UILabel()
        nameL.text = item.name; nameL.font = XYQTheme.title(16); nameL.textColor = XYQTheme.textPrimary
        nameL.translatesAutoresizingMaskIntoConstraints = false
        let detailL = UILabel()
        detailL.text = item.detail; detailL.font = XYQTheme.body(13); detailL.textColor = XYQTheme.textSecondary
        detailL.numberOfLines = 2
        detailL.translatesAutoresizingMaskIntoConstraints = false

        let buyBtn = XYQButton(title: "\(item.cost)", style: .gold)
        buyBtn.translatesAutoresizingMaskIntoConstraints = false
        let owned = !item.consumable && UserDefaults.standard.bool(forKey: "xyq_owns_\(item.id)")
        if owned { buyBtn.setTitle("Owned") }
        buyBtn.addAction(UIAction { [weak self] _ in self?.purchase(item, button: buyBtn) }, for: .touchUpInside)

        [iconWrap, nameL, detailL, buyBtn].forEach { panel.addSubview($0) }
        iconWrap.addSubview(icon)
        NSLayoutConstraint.activate([
            iconWrap.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 14),
            iconWrap.centerYAnchor.constraint(equalTo: panel.centerYAnchor),
            iconWrap.widthAnchor.constraint(equalToConstant: 54),
            iconWrap.heightAnchor.constraint(equalToConstant: 54),
            icon.centerXAnchor.constraint(equalTo: iconWrap.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: iconWrap.centerYAnchor),

            nameL.topAnchor.constraint(equalTo: panel.topAnchor, constant: 16),
            nameL.leadingAnchor.constraint(equalTo: iconWrap.trailingAnchor, constant: 12),
            nameL.trailingAnchor.constraint(equalTo: buyBtn.leadingAnchor, constant: -10),

            detailL.topAnchor.constraint(equalTo: nameL.bottomAnchor, constant: 2),
            detailL.leadingAnchor.constraint(equalTo: iconWrap.trailingAnchor, constant: 12),
            detailL.trailingAnchor.constraint(equalTo: buyBtn.leadingAnchor, constant: -10),

            buyBtn.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -14),
            buyBtn.centerYAnchor.constraint(equalTo: panel.centerYAnchor),
            buyBtn.widthAnchor.constraint(equalToConstant: 84),
            buyBtn.heightAnchor.constraint(equalToConstant: 48),
        ])
        return panel
    }

    private func purchase(_ item: Item, button: XYQButton) {
        let d = UserDefaults.standard
        if !item.consumable && d.bool(forKey: "xyq_owns_\(item.id)") {
            XYQHaptics.warning(); return
        }
        guard XYQStore.coins >= item.cost else {
            XYQHaptics.warning()
            let alert = UIAlertController(title: "Not Enough Coins",
                                          message: "Clear more levels to earn coins.",
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        XYQStore.coins -= item.cost
        topBar.refreshCoins()
        XYQHaptics.success()
        if item.consumable {
            let key = "xyq_inv_\(item.id)"
            d.set(d.integer(forKey: key) + 5, forKey: key)
            button.setTitle("\(item.cost)")
        } else {
            d.set(true, forKey: "xyq_owns_\(item.id)")
            button.setTitle("Owned")
        }
    }
}
