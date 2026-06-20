//
//  XYQSettingsViewController.swift
//  Mahjong Twin Realms
//

import UIKit

final class XYQSettingsViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?
    private let topBar = XYQTopBar(title: "Settings")

    init() { super.init(backgroundImageName: "menu_bg") }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.onBack = { [weak self] in self?.coordinator?.pop() }
        view.addSubview(topBar)

        let soundRow = makeToggleRow(title: "Sound Effects", isOn: XYQStore.soundOn) { on in
            XYQStore.soundOn = on
        }
        let hapticsRow = makeToggleRow(title: "Haptics", isOn: XYQStore.hapticsOn) { on in
            XYQStore.hapticsOn = on
        }

        let tutorialBtn = XYQButton(title: "How to Play", style: .secondary)
        tutorialBtn.addAction(UIAction { [weak self] _ in self?.coordinator?.showTutorial() }, for: .touchUpInside)

        let resetBtn = XYQButton(title: "Reset Progress", style: .ghost)
        resetBtn.addAction(UIAction { [weak self] _ in self?.confirmReset() }, for: .touchUpInside)

        let versionL = UILabel()
        versionL.text = "Mahjong Nexus: Twin Realms  v1.0"
        versionL.font = XYQTheme.body(12)
        versionL.textColor = XYQTheme.textMuted
        versionL.textAlignment = .center
        versionL.translatesAutoresizingMaskIntoConstraints = false

        let stack = UIStackView(arrangedSubviews: [soundRow, hapticsRow, tutorialBtn, resetBtn])
        stack.axis = .vertical; stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack); view.addSubview(versionL)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 56),

            stack.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 24),
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: isPad ? 0.6 : 0.88),

            versionL.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            versionL.centerXAnchor.constraint(equalTo: view.centerXAnchor),
        ])
    }

    private func makeToggleRow(title: String, isOn: Bool, onChange: @escaping (Bool) -> Void) -> XYQPanel {
        let panel = XYQPanel()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.heightAnchor.constraint(equalToConstant: 60).isActive = true
        let label = UILabel()
        label.text = title; label.font = XYQTheme.body(16); label.textColor = XYQTheme.textPrimary
        label.translatesAutoresizingMaskIntoConstraints = false
        let toggle = UISwitch()
        toggle.isOn = isOn
        toggle.onTintColor = XYQTheme.jade
        toggle.translatesAutoresizingMaskIntoConstraints = false
        toggle.addAction(UIAction { _ in XYQHaptics.tap(); onChange(toggle.isOn) }, for: .valueChanged)
        panel.addSubview(label); panel.addSubview(toggle)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 18),
            label.centerYAnchor.constraint(equalTo: panel.centerYAnchor),
            toggle.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -18),
            toggle.centerYAnchor.constraint(equalTo: panel.centerYAnchor),
        ])
        return panel
    }

    private func confirmReset() {
        let alert = UIAlertController(title: "Reset Progress?",
                                      message: "All levels, stars and coins will be reset. This cannot be undone.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Reset", style: .destructive) { _ in
            let d = UserDefaults.standard
            for key in d.dictionaryRepresentation().keys where key.hasPrefix("xyq_") {
                d.removeObject(forKey: key)
            }
            XYQHaptics.warning()
        })
        present(alert, animated: true)
    }
}
