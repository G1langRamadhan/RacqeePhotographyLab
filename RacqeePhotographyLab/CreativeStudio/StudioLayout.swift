import CoreGraphics

struct StudioLayout {
    let size: CGSize
    let photoCells: [CGRect]
    let header: CGRect?
    let footer: CGRect?
    let stats: CGRect?
    let filmMarkings: Bool

    init(configuration: StudioConfiguration) {
        size = configuration.canvas.size
        let width = size.width
        let height = size.height
        let template = configuration.template
        let margin = width * (template == .film ? 0.093 : 0.055)
        let gap = (width * 0.019).rounded()
        let hasStats = template.category != .frames && !(configuration.activity?.fields.isEmpty ?? true)
        let hasCaption = template != .noFrame && configuration.caption.hasContent
        let hasHeadline = !configuration.caption.visibleTitle.isEmpty
        let statsHeight = hasStats ? width * (template.category == .activity ? 0.202 : 0.115) : 0
        let bounds = CGRect(x: margin, y: margin, width: width - 2 * margin, height: height - 2 * margin)
        var header: CGRect?
        var footer: CGRect?
        var stats: CGRect?
        var photos = bounds

        switch template {
        case .noFrame:
            photos = CGRect(origin: .zero, size: size)
        case .editorial, .activityEditorial:
            if hasCaption {
                let height = width * (hasHeadline ? 0.136 : 0.071)
                header = CGRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: height)
                photos.origin.y += height + gap
                photos.size.height -= height + gap
            }
        default:
            if hasCaption {
                let height = width * (hasHeadline ? (template.category == .photoGrid ? 0.081 : 0.104) : 0.051)
                footer = CGRect(x: bounds.minX, y: bounds.maxY - height, width: bounds.width, height: height)
                photos.size.height -= height + gap
            }
        }
        if statsHeight > 0 {
            photos.size.height -= statsHeight + gap
            stats = CGRect(x: photos.minX, y: photos.maxY + gap, width: photos.width, height: statsHeight)
        }

        self.header = header
        self.footer = footer
        self.stats = stats
        filmMarkings = template == .film && configuration.showFilmMarkings

        let half = (photos.width - gap) / 2
        switch template {
        case .courtStory, .gameDay:
            let rowSpace = photos.height - gap
            let heroHeight = min(photos.width * 0.72, rowSpace * 0.43, max(rowSpace * 0.29, rowSpace - half * 1.03))
            let portraitHeight = photos.height - heroHeight - gap
            let heroOnTop = template == .gameDay
            let heroY = heroOnTop ? photos.minY : photos.minY + portraitHeight + gap
            let pairY = heroOnTop ? photos.minY + heroHeight + gap : photos.minY
            let hero = CGRect(x: photos.minX, y: heroY, width: photos.width, height: heroHeight)
            let left = CGRect(x: photos.minX, y: pairY, width: half, height: portraitHeight)
            let right = CGRect(x: left.maxX + gap, y: pairY, width: half, height: portraitHeight)
            photoCells = heroOnTop ? [hero, left, right] : [left, right, hero]
        case .contactSheet:
            let rowHeight = (photos.height - gap) / 2
            photoCells = (0..<4).map { index in
                CGRect(x: photos.minX + CGFloat(index % 2) * (half + gap),
                       y: photos.minY + CGFloat(index / 2) * (rowHeight + gap),
                       width: half, height: rowHeight)
            }
        default:
            photoCells = [photos]
        }
    }

    func photoRect(at index: Int, crop: SourceCrop, template: StudioTemplate) -> CGRect {
        let cell = photoCells[index]
        guard template.category != .photoGrid && template != .noFrame else { return cell }
        let scale = min(cell.width / CGFloat(crop.width), cell.height / CGFloat(crop.height))
        let width = CGFloat(crop.width) * scale
        let height = CGFloat(crop.height) * scale
        return CGRect(x: cell.midX - width / 2, y: cell.midY - height / 2, width: width, height: height)
    }
}
