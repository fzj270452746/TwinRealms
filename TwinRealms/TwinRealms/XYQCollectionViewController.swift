//
//  XYQCollectionViewController.swift
//  Mahjong Twin Realms
//
//  Showcases all 27 real Mahjong tiles (code-rendered). Discovered tiles are
//  shown in full; undiscovered ones are dimmed — encourages exploration.
//

import UIKit

final class XYQCollectionViewController: XYQBaseViewController {
    weak var coordinator: XYQAppCoordinator?
    private let topBar = XYQTopBar(title: "Tile Collection")
    private var collectionView: UICollectionView!

    private let suits: [XYQSuit] = [.bamboo, .circle, .wan]

    init() { super.init(backgroundImageName: "menu_bg") }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.onBack = { [weak self] in self?.coordinator?.pop() }
        view.addSubview(topBar)

        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 12
        layout.minimumLineSpacing = 16
        layout.sectionInset = UIEdgeInsets(top: 14, left: 18, bottom: 24, right: 18)
        layout.headerReferenceSize = CGSize(width: view.bounds.width, height: 40)

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(XYQTileCell.self, forCellWithReuseIdentifier: "tile")
        collectionView.register(XYQSectionHeader.self,
                                forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
                                withReuseIdentifier: "header")
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 56),

            collectionView.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }
}

extension XYQCollectionViewController: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    func numberOfSections(in collectionView: UICollectionView) -> Int { suits.count }
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { 9 }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "tile", for: indexPath) as! XYQTileCell
        let face = XYQTileFace(suit: suits[indexPath.section], value: indexPath.item + 1)
        let discovered = XYQStore.discoveredFaces.contains(face.logicName)
        cell.configure(face: face, discovered: discovered)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "header", for: indexPath) as! XYQSectionHeader
        let names = ["Bamboo  条", "Circles  筒", "Characters  萬"]
        header.setTitle(names[indexPath.section])
        return header
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let perRow: CGFloat = isPad ? 6 : 4
        let inset: CGFloat = 18 * 2
        let spacing: CGFloat = 12 * (perRow - 1)
        let w = (collectionView.bounds.width - inset - spacing) / perRow
        return CGSize(width: w, height: w * 1.3)
    }
}

// MARK: - Tile cell
final class XYQTileCell: UICollectionViewCell {
    private let imageView = UIImageView()
    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        label.font = XYQTheme.body(11)
        label.textColor = XYQTheme.textMuted
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(imageView); contentView.addSubview(label)
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16),
            label.topAnchor.constraint(equalTo: imageView.bottomAnchor, constant: 2),
            label.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(face: XYQTileFace, discovered: Bool) {
        let size = CGSize(width: 120, height: 156)
        imageView.image = XYQAssetManager.shared.tileImage(for: face, size: size)
        imageView.alpha = discovered ? 1 : 0.18
        label.text = discovered ? face.logicName.replacingOccurrences(of: "_", with: " ") : "???"
    }
}

// MARK: - Section header
final class XYQSectionHeader: UICollectionReusableView {
    private let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame)
        label.font = XYQTheme.title(18)
        label.textColor = XYQTheme.textPrimary
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
    func setTitle(_ t: String) { label.text = t }
}
