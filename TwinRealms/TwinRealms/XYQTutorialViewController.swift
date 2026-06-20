//
//  XYQTutorialViewController.swift
//  Mahjong Twin Realms
//
//  Paged how-to-play with real tiles, explaining both modes and tile types.
//

import UIKit

final class XYQTutorialViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?
    private let topBar = XYQTopBar(title: "How to Play")
    private let pageContainer = UIView()
    private let pageControl = UIPageControl()
    private var currentPage = 0
    private var currentPageView: UIView?

    private struct Page {
        let title: String
        let body: String
        let faces: [XYQTileFace]
    }

    private let pages: [Page] = [
        Page(title: "Real Mahjong Tiles",
             body: "Every tile uses authentic Mahjong suits: Bamboo (条), Circles (筒) and Characters (萬), numbered 1–9. Symbols are drawn on a ceramic base for a true, readable look.",
             faces: [XYQTileFace(suit: .bamboo, value: 2), XYQTileFace(suit: .circle, value: 5), XYQTileFace(suit: .wan, value: 8)]),
        Page(title: "Mode A — Link Match",
             body: "Tap two identical tiles. They clear only if a clear path connects them with at most two turns. No path means no match — plan your order to keep routes open.",
             faces: [XYQTileFace(suit: .bamboo, value: 4), XYQTileFace(suit: .bamboo, value: 4)]),
        Page(title: "Mode B — Path Strategy",
             body: "Drag through neighbouring related tiles (same suit or same value) to plan a chain of 3 or more, then Execute. Moves are limited — every chain counts toward the objective.",
             faces: [XYQTileFace(suit: .circle, value: 3), XYQTileFace(suit: .circle, value: 7), XYQTileFace(suit: .wan, value: 7)]),
        Page(title: "Earn Stars & Coins",
             body: "Finish efficiently for up to 3 stars. Spend coins on Hints and Shuffles when you're stuck. Clear levels to unlock the next on the map.",
             faces: [XYQTileFace(suit: .wan, value: 1)]),
    ]

    init() { super.init(backgroundImageName: "menu_bg") }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.onBack = { [weak self] in
            if self?.presentingViewController != nil { self?.dismiss(animated: true) }
            else { self?.coordinator?.pop() }
        }
        view.addSubview(topBar)

        pageContainer.translatesAutoresizingMaskIntoConstraints = false
        pageContainer.clipsToBounds = true
        view.addSubview(pageContainer)

        let swipeLeft = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
        swipeLeft.direction = .left
        pageContainer.addGestureRecognizer(swipeLeft)
        let swipeRight = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
        swipeRight.direction = .right
        pageContainer.addGestureRecognizer(swipeRight)

        pageControl.numberOfPages = pages.count
        pageControl.currentPageIndicatorTintColor = XYQTheme.gold
        pageControl.pageIndicatorTintColor = XYQTheme.textMuted
        pageControl.translatesAutoresizingMaskIntoConstraints = false
        pageControl.addTarget(self, action: #selector(pageControlChanged), for: .valueChanged)
        view.addSubview(pageControl)

        let doneBtn = XYQButton(title: "Got It", style: .primary)
        doneBtn.translatesAutoresizingMaskIntoConstraints = false
        doneBtn.addAction(UIAction { [weak self] _ in
            if self?.presentingViewController != nil { self?.dismiss(animated: true) }
            else { self?.coordinator?.pop() }
        }, for: .touchUpInside)
        view.addSubview(doneBtn)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 56),

            pageContainer.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 10),
            pageContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            pageContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            pageContainer.bottomAnchor.constraint(equalTo: pageControl.topAnchor, constant: -10),

            pageControl.bottomAnchor.constraint(equalTo: doneBtn.topAnchor, constant: -14),
            pageControl.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            doneBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            doneBtn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),
            doneBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
        ])

        showPage(0, animated: false)
    }

    private func showPage(_ index: Int, animated: Bool) {
        let nextIndex = max(0, min(index, pages.count - 1))
        currentPage = nextIndex
        pageControl.currentPage = nextIndex

        let nextView = makePageView(pages[nextIndex])
        nextView.alpha = animated ? 0 : 1
        pageContainer.addSubview(nextView)
        NSLayoutConstraint.activate([
            nextView.topAnchor.constraint(equalTo: pageContainer.topAnchor),
            nextView.bottomAnchor.constraint(equalTo: pageContainer.bottomAnchor),
            nextView.leadingAnchor.constraint(equalTo: pageContainer.leadingAnchor),
            nextView.trailingAnchor.constraint(equalTo: pageContainer.trailingAnchor),
        ])

        let oldView = currentPageView
        currentPageView = nextView
        guard animated else {
            oldView?.removeFromSuperview()
            return
        }
        UIView.animate(withDuration: 0.2, animations: {
            nextView.alpha = 1
            oldView?.alpha = 0
        }, completion: { _ in
            oldView?.removeFromSuperview()
        })
    }

    @objc private func handleSwipe(_ gesture: UISwipeGestureRecognizer) {
        if gesture.direction == .left { showPage(currentPage + 1, animated: true) }
        if gesture.direction == .right { showPage(currentPage - 1, animated: true) }
    }

    @objc private func pageControlChanged() {
        showPage(pageControl.currentPage, animated: true)
    }

    private func makePageView(_ page: Page) -> UIView {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.backgroundColor = XYQTheme.surface.withAlphaComponent(0.62)
        v.layer.cornerRadius = 24
        v.layer.cornerCurve = .continuous
        v.layer.borderWidth = 1
        v.layer.borderColor = XYQTheme.stroke.cgColor

        let content = UIStackView()
        content.axis = .vertical
        content.alignment = .fill
        content.spacing = 22
        content.translatesAutoresizingMaskIntoConstraints = false

        let tileRow = UIStackView()
        tileRow.axis = .horizontal; tileRow.spacing = 10; tileRow.distribution = .equalCentering
        tileRow.translatesAutoresizingMaskIntoConstraints = false
        for f in page.faces {
            let iv = UIImageView(image: XYQAssetManager.shared.tileImage(for: f, size: CGSize(width: 150, height: 195)))
            iv.contentMode = .scaleAspectFit
            iv.translatesAutoresizingMaskIntoConstraints = false
            iv.widthAnchor.constraint(equalToConstant: 84).isActive = true
            iv.heightAnchor.constraint(equalToConstant: 109).isActive = true
            tileRow.addArrangedSubview(iv)
        }

        let titleL = UILabel()
        titleL.text = page.title; titleL.font = XYQTheme.title(24); titleL.textColor = XYQTheme.textPrimary
        titleL.textAlignment = .center; titleL.numberOfLines = 0
        titleL.translatesAutoresizingMaskIntoConstraints = false

        let bodyL = UILabel()
        bodyL.text = page.body; bodyL.font = XYQTheme.body(16); bodyL.textColor = XYQTheme.textSecondary
        bodyL.textAlignment = .center; bodyL.numberOfLines = 0
        bodyL.translatesAutoresizingMaskIntoConstraints = false

        [tileRow, titleL, bodyL].forEach { content.addArrangedSubview($0) }
        v.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 30),
            content.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -30),
            content.centerYAnchor.constraint(equalTo: v.centerYAnchor),
            content.topAnchor.constraint(greaterThanOrEqualTo: v.topAnchor, constant: 24),
            content.bottomAnchor.constraint(lessThanOrEqualTo: v.bottomAnchor, constant: -24),
            titleL.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            titleL.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            bodyL.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            bodyL.trailingAnchor.constraint(equalTo: content.trailingAnchor),
        ])
        return v
    }
}
