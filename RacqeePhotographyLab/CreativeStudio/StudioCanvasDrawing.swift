import CoreGraphics
import CoreText
import Foundation

/// Canvas measurements use full-resolution pixels from the top-left, including at preview scale.
struct StudioCanvasDrawing {
    private let configuration: StudioConfiguration
    private let layout: StudioLayout
    private let context: CGContext
    private let theme: Theme

    init(configuration: StudioConfiguration, layout: StudioLayout, preview: Bool) throws {
        self.configuration = configuration
        self.layout = layout
        theme = Theme(template: configuration.template, palette: configuration.palette)
        let scale = preview ? 1080 / max(layout.size.width, layout.size.height) : 1
        let width = Int((layout.size.width * scale).rounded())
        let height = Int((layout.size.height * scale).rounded())
        guard let sRGB = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: sRGB, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { throw StudioError.canvas }
        self.context = context
        context.scaleBy(x: scale, y: scale)
        context.interpolationQuality = .high
        fill(CGRect(origin: .zero, size: layout.size), color: theme.paper)
    }

    func drawPhoto(_ image: CGImage, native: CGSize, record: StudioPhotoRecord, index: Int) throws {
        let crop = record.placementCrop
        guard crop.width > 0, crop.height > 0, crop.x >= 0, crop.y >= 0,
              CGFloat(crop.x + crop.width) <= native.width, CGFloat(crop.y + crop.height) <= native.height
        else { throw StudioError.changed }
        let destination = layout.photoRect(at: index, crop: crop, template: configuration.template)
        let fillScale = max(destination.width / CGFloat(crop.width), destination.height / CGFloat(crop.height))
        // A preview proxy can round by a pixel. Scale uniformly and center the proxy against native geometry.
        let samplingScale = max(native.width / CGFloat(image.width), native.height / CGFloat(image.height))
        let drawnWidth = CGFloat(image.width) * fillScale * samplingScale
        let drawnHeight = CGFloat(image.height) * fillScale * samplingScale
        let imageMidX = destination.midX + (native.width / 2 - CGFloat(crop.x) - CGFloat(crop.width) / 2) * fillScale
        let imageMidY = destination.midY + (native.height / 2 - CGFloat(crop.y) - CGFloat(crop.height) / 2) * fillScale
        let drawn = CGRect(x: imageMidX - drawnWidth / 2, y: imageMidY - drawnHeight / 2,
                           width: drawnWidth, height: drawnHeight)
        context.saveGState()
        context.clip(to: bottomOrigin(destination))
        context.draw(image, in: bottomOrigin(drawn))
        context.restoreGState()
    }

    func finish() throws -> CGImage {
        if layout.filmMarkings { drawFilmMarkings() }
        if let header = layout.header { drawCaption(in: header, header: true) }
        if let footer = layout.footer { drawCaption(in: footer, header: false) }
        if let stats = layout.stats, let activity = configuration.activity { drawActivity(activity, in: stats) }
        guard let image = context.makeImage() else { throw StudioError.canvas }
        return image
    }

    private func drawCaption(in box: CGRect, header: Bool) {
        let caption = configuration.caption
        let editorial = configuration.template == .editorial || configuration.template == .activityEditorial
        let fullWidth = layout.size.width
        let metaSize = fullWidth * (configuration.template == .film ? 0.022 : 0.024)
        let ruleY = header ? box.maxY - 4 : box.minY
        fill(CGRect(x: box.minX, y: ruleY, width: box.width, height: 2), color: theme.rule)
        if editorial {
            fill(CGRect(x: box.minX, y: ruleY - 2, width: box.width * 0.14, height: 6), color: theme.accent)
        }

        let metaBaseline = header && caption.visibleTitle.isEmpty ? box.minY + metaSize * 1.35 : box.maxY - metaSize * 0.32
        let detailsWidth = caption.showBrand ? box.width * 0.72 : box.width
        drawText(caption.details, x: box.minX, baseline: metaBaseline, width: detailsWidth, size: metaSize,
                 font: configuration.template == .film ? "Menlo-Regular" : "HelveticaNeue-Medium", color: theme.muted)
        if caption.showBrand {
            drawText("RACQEE", x: box.maxX - box.width * 0.23, baseline: metaBaseline, width: box.width * 0.23,
                     size: metaSize, font: "HelveticaNeue-Bold", color: theme.ink, rightAligned: true)
        }
        if !caption.visibleTitle.isEmpty {
            let titleSize = min(fullWidth * (header ? 0.075 : 0.051), box.height * 0.48)
            drawText(caption.visibleTitle, x: box.minX, baseline: box.minY + titleSize * 1.12,
                     width: box.width, size: titleSize,
                     font: editorial ? "HelveticaNeue-CondensedBlack" : "Georgia-Bold", color: theme.ink)
        }
    }

    private func drawActivity(_ activity: DemoTennisActivity, in box: CGRect) {
        let fields = activity.fields
        guard !fields.isEmpty else { return }
        let card = configuration.template != .activityEditorial
        let inset = layout.size.width * 0.025
        if card { fill(box, color: theme.panel) }
        fill(CGRect(x: box.minX, y: box.minY, width: box.width, height: 4), color: theme.accent)

        let labelSize = min(layout.size.width * 0.019, box.height * 0.18)
        let valueSize = min(layout.size.width * 0.063, box.height * 0.37)
        let left = box.minX + inset
        let width = box.width - inset * 2
        let isGrid = configuration.template.category == .photoGrid

        let demoWidth = min(width * 0.38, labelSize * 7.7)
        let baseline = box.minY + box.height * 0.24
        drawText("DEMO DATA", x: left, baseline: baseline, width: demoWidth, size: labelSize,
                 font: "HelveticaNeue-Bold", color: theme.ink)
        if !isGrid {
            drawText("TENNIS SESSION", x: left + demoWidth, baseline: baseline, width: width - demoWidth,
                     size: labelSize, font: "HelveticaNeue-Medium", color: theme.muted, rightAligned: true)
        }

        let fieldWidth = width / CGFloat(fields.count)
        for (index, field) in fields.enumerated() {
            let x = left + CGFloat(index) * fieldWidth
            if index > 0 {
                fill(CGRect(x: x - inset * 0.32, y: box.minY + box.height * 0.34,
                            width: 2, height: box.height * 0.52), color: theme.rule)
            }
            drawText(field.value, x: x, baseline: box.minY + box.height * 0.65, width: fieldWidth - inset * 0.5,
                     size: valueSize, font: "HelveticaNeue-CondensedBlack", color: theme.ink)
            // Keep the full labels readable on four-column cards.
            let labelWidth = fieldWidth - inset * 0.5
            let fieldSize = min(labelSize, labelWidth / 11)
            drawText(field.label, x: x, baseline: box.minY + box.height * 0.87, width: labelWidth,
                     size: fieldSize, font: "HelveticaNeue-Medium", color: theme.muted)
        }
    }

    private func drawFilmMarkings() {
        let photo = layout.photoCells[0]
        let unit = layout.size.width * 0.018
        let spacing = unit * 2.55
        let count = Int(photo.height / spacing)
        for index in 0..<count {
            let y = photo.minY + (CGFloat(index) + 0.5) * spacing
            for x in [photo.minX * 0.48, layout.size.width - photo.minX * 0.48] {
                let hole = CGRect(x: x - unit * 0.62, y: y - unit / 2, width: unit * 1.24, height: unit)
                context.setFillColor(theme.rule)
                context.addPath(CGPath(roundedRect: bottomOrigin(hole), cornerWidth: unit * 0.18, cornerHeight: unit * 0.18,
                                       transform: nil))
                context.fillPath()
            }
        }
    }

    private func drawText(_ text: String, x: CGFloat, baseline: CGFloat, width: CGFloat, size: CGFloat, font: String,
                          color: CGColor, rightAligned: Bool = false) {
        guard !text.isEmpty, width > 0 else { return }
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): CTFontCreateWithName(font as CFString, size, nil),
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color
        ]
        let clean = text.split(whereSeparator: \.isNewline).joined(separator: " ")
        var line = CTLineCreateWithAttributedString(NSAttributedString(string: clean, attributes: attributes))
        if CTLineGetTypographicBounds(line, nil, nil, nil) > width {
            let token = CTLineCreateWithAttributedString(NSAttributedString(string: "…", attributes: attributes))
            guard let truncated = CTLineCreateTruncatedLine(line, width, .end, token) else { return }
            line = truncated
        }
        let textWidth = CTLineGetTypographicBounds(line, nil, nil, nil)
        context.textMatrix = .identity
        context.textPosition = CGPoint(x: rightAligned ? x + width - textWidth : x, y: layout.size.height - baseline)
        CTLineDraw(line, context)
    }

    private func bottomOrigin(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: layout.size.height - rect.maxY, width: rect.width, height: rect.height)
    }

    private func fill(_ rect: CGRect, color: CGColor) {
        context.setFillColor(color)
        context.fill(bottomOrigin(rect))
    }

    private struct Theme {
        let paper: CGColor
        let ink: CGColor
        let muted: CGColor
        let rule: CGColor
        let accent: CGColor
        let panel: CGColor

        init(template: StudioTemplate, palette: StudioPalette) {
            if palette == .dark {
                paper = template == .film ? Self.rgb(35, 29, 25) : Self.rgb(18, 32, 26)
                ink = Self.rgb(249, 244, 226)
                muted = Self.rgb(194, 191, 170)
                rule = Self.rgb(90, 98, 81)
                accent = Self.rgb(197, 224, 113)
                panel = Self.rgb(34, 51, 41)
            } else {
                paper = Self.rgb(249, 245, 232)
                ink = Self.rgb(24, 39, 31)
                muted = Self.rgb(76, 84, 68)
                rule = Self.rgb(188, 190, 173)
                accent = Self.rgb(63, 108, 61)
                panel = Self.rgb(233, 234, 217)
            }
        }

        private static func rgb(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> CGColor {
            CGColor(srgbRed: red / 255, green: green / 255, blue: blue / 255, alpha: 1)
        }
    }
}
