import CoreGraphics
import CoreText
import Foundation

struct OverlayDrawing {
    let request: OverlayRequest
    let geometry: OverlayGeometry
    private let context: CGContext
    private let ink: CGColor
    private var config: OverlayConfiguration { request.configuration }
    private var size: CGSize { geometry.bounds.size }

    init(request: OverlayRequest, geometry: OverlayGeometry, outputSize: CGSize, maximum: CGFloat?) throws {
        self.request = request
        self.geometry = geometry
        ink = request.configuration.ink.cgColor
        let size = geometry.bounds.size
        let longEdge = max(outputSize.width, outputSize.height)
        let previewScale = min(1, (maximum ?? longEdge) / longEdge)
        let width = max(1, Int((outputSize.width * previewScale).rounded()))
        let height = max(1, Int((outputSize.height * previewScale).rounded()))
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let bitmap = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                     bytesPerRow: 0, space: colorSpace,
                                     bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { throw OverlayRenderError.canvas }
        context = bitmap
        let scale = max(CGFloat(width) / size.width, CGFloat(height) / size.height)
        context.translateBy(x: (CGFloat(width) - size.width * scale) / 2, y: (CGFloat(height) - size.height * scale) / 2)
        context.scaleBy(x: scale, y: scale)
        context.interpolationQuality = .high
        context.clear(geometry.bounds)
    }

    func render(photo: CGImage?, subject: OverlaySubject?, map: CourtSnapshot?, includeOverlay: Bool) throws -> CGImage {
        if let photo {
            context.setFillColor(OverlayInk.black.cgColor)
            context.fill(geometry.bounds)
            context.draw(photo, in: bottomOrigin(geometry.photoRect))
        }
        if includeOverlay, let category = config.template.category {
            switch category {
            case .stats: drawStats(snapshot: map)
            case .headline, .depth:
                let depth = category == .depth
                if depth, let mask = subject?.mask {
                    // Subtract subject coverage from the type layer. The alpha PNG never contains the player or background.
                    context.beginTransparencyLayer(auxiliaryInfo: nil)
                    drawTypography(depth: true)
                    context.saveGState()
                    context.setBlendMode(.destinationOut)
                    context.draw(mask, in: bottomOrigin(geometry.fullSourceRect))
                    context.restoreGState()
                    context.endTransparencyLayer()
                } else if !depth {
                    drawTypography(depth: false)
                }
                if config.showBrand {
                    text("RACQEE", in: CGRect(x: geometry.safe.minX, y: geometry.safe.maxY - size.width * 0.032,
                                              width: geometry.safe.width, height: size.width * 0.032),
                         preferred: size.width * 0.02, font: "AvenirNext-DemiBold")
                }
            }
        }
        guard let output = context.makeImage() else { throw OverlayRenderError.canvas }
        return output
    }

    private func drawTypography(depth: Bool) {
        let box = geometry.typographyBox(depth: depth)
        let type = config.typography
        let title = type.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let subtitle = type.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let metadata = type.metadata
        let hasMetadata = !metadata.isEmpty
        let hasSubtitle = !subtitle.isEmpty
        let hasTitle = !title.isEmpty
        let metaHeight = hasMetadata ? box.height * 0.125 : 0
        let subtitleHeight = hasSubtitle ? box.height * (hasTitle ? 0.22 : 0.37) : 0
        let spacing = (hasMetadata || hasSubtitle) && hasTitle ? box.height * 0.022 : 0
        let titleHeight = hasTitle ? min(box.height * 0.64, box.height - metaHeight - subtitleHeight - spacing * 2) : 0
        let height = metaHeight + titleHeight + subtitleHeight + spacing * ((hasMetadata ? 1 : 0) + (hasSubtitle ? 1 : 0))
        var y = depth ? box.midY - height / 2 : box.minY
        if hasMetadata {
            text(metadata, in: CGRect(x: box.minX, y: y, width: box.width, height: metaHeight),
                 preferred: size.width * 0.027, font: "AvenirNext-DemiBold")
            y += metaHeight + spacing
        }
        if hasTitle {
            text(title, in: CGRect(x: box.minX, y: y, width: box.width, height: titleHeight),
                 preferred: size.width * (depth ? 0.205 : 0.185) * type.titleSize, font: type.font.postScriptName, maxLines: 2)
            y += titleHeight + spacing
        }
        if hasSubtitle {
            text(subtitle, in: CGRect(x: box.minX, y: y, width: box.width, height: subtitleHeight),
                 preferred: size.width * 0.063 * type.subtitleSize, font: type.font.postScriptName, maxLines: 2)
        }
    }

    private struct Stat {
        let label: String
        let value: String?
    }

    private func drawStats(snapshot: CourtSnapshot?) {
        let activity = request.activity
        let stats = [
            Stat(label: "Forehand detections", value: activity.detectedForehands.map(String.init)),
            Stat(label: "Backhand detections", value: activity.detectedBackhands.map(String.init)),
            Stat(label: "Avg. heart rate", value: activity.averageBPM.map { "\($0) BPM" }),
            Stat(label: "Duration", value: activity.durationText),
            Stat(label: "Calories", value: activity.calories.map { "\($0) kcal" })
        ]
        let frame = OverlayGeometry.statsFrame(template: config.template, placement: config.placement, size: size,
                                               story: request.canvas == .story)
        let box = CGRect(x: frame.minX * size.width, y: frame.minY * size.height,
                         width: frame.width * size.width, height: frame.height * size.height)
        let activeStats = config.template == .courtMap ? Array(stats.prefix(4)) : stats
        let hasStats = activeStats.contains { $0.value != nil }
        let meta = [hasStats ? "DEMO DATA" : "", activity.sessionDate, config.showBrand ? "RACQEE" : ""]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.joined(separator: "  /  ")
        let metaHeight = meta.isEmpty ? 0 : box.height * 0.102
        let content = CGRect(x: box.minX, y: box.minY, width: box.width, height: box.height - metaHeight)
        if config.template == .courtMap, let snapshot {
            let mapWidth = content.width * (hasStats ? 0.44 : 0.66)
            let mapBox = CGRect(x: hasStats ? content.maxX - mapWidth : content.midX - mapWidth / 2,
                                y: content.minY, width: mapWidth, height: content.height)
            drawMap(snapshot, in: mapBox)
            if hasStats {
                drawRows([Array(stats.prefix(2)), Array(stats[2..<4])],
                         in: CGRect(x: content.minX, y: content.minY, width: content.width * 0.53, height: content.height),
                         emphasizeFirst: false)
            }
        } else if config.template == .verticalStats {
            drawRows(stats.map { [$0] }, in: content, emphasizeFirst: false)
        } else {
            drawRows([Array(stats.prefix(2)), Array(activeStats.dropFirst(2))], in: content,
                     emphasizeFirst: config.template == .sessionFive)
        }
        if !meta.isEmpty {
            text(meta, in: CGRect(x: box.minX, y: content.maxY, width: box.width, height: metaHeight),
                 preferred: metaHeight * 0.71, font: "AvenirNext-DemiBold")
        }
    }

    private func drawRows(_ rows: [[Stat]], in box: CGRect, emphasizeFirst: Bool) {
        let visible = rows.map { $0.filter { $0.value != nil } }.filter { !$0.isEmpty }
        guard !visible.isEmpty else { return }
        let first = emphasizeFirst && visible.count > 1 ? 0.55 : 1.0 / CGFloat(visible.count)
        var top = box.minY
        for (index, row) in visible.enumerated() {
            let height = box.height * (index == 0 ? first : (1 - first) / CGFloat(visible.count - 1))
            let width = box.width / CGFloat(row.count)
            for (column, stat) in row.enumerated() {
                guard let value = stat.value else { continue }
                let x = box.minX + CGFloat(column) * width + width * 0.035
                let cellWidth = width * 0.93
                text(value, in: CGRect(x: x, y: top + height * 0.025, width: cellWidth, height: height * 0.61),
                     preferred: min(height * 0.69, width * 0.46), font: "AvenirNext-Heavy")
                text(stat.label.uppercased(), in: CGRect(x: x, y: top + height * 0.65, width: cellWidth, height: height * 0.27),
                     preferred: min(height * 0.23, width * 0.117), font: "AvenirNext-DemiBold", maxLines: 2)
            }
            top += height
        }
    }

    private func drawMap(_ snapshot: CourtSnapshot, in box: CGRect) {
        let name = snapshot.court.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let caption = name.isEmpty ? "Apple Maps" : name + "  ·  Apple Maps"
        let nameHeight = box.height * 0.13
        let space = box.insetBy(dx: box.width * 0.018, dy: box.height * 0.035)
        let drawableHeight = space.height - nameHeight
        let scale = min(space.width / CGFloat(snapshot.image.width), drawableHeight / CGFloat(snapshot.image.height))
        let width = CGFloat(snapshot.image.width) * scale
        let height = CGFloat(snapshot.image.height) * scale
        let map = CGRect(x: box.midX - width / 2, y: box.minY + (drawableHeight - height) / 2, width: width, height: height)
        let padding = max(3, box.width * 0.014)
        let outline = bottomOrigin(map.insetBy(dx: -padding, dy: -padding))
        let path = CGPath(roundedRect: outline, cornerWidth: padding * 2.4, cornerHeight: padding * 2.4, transform: nil)
        context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.93))
        context.addPath(path)
        context.fillPath()
        // Keep the full system snapshot, including any attribution at its edges.
        context.draw(snapshot.image, in: bottomOrigin(map))
        let pinSize = min(map.width, map.height) * 0.085
        let x = map.minX + snapshot.marker.x * map.width
        let y = map.minY + snapshot.marker.y * map.height
        context.setFillColor(OverlayInk.green.cgColor)
        context.fillEllipse(in: bottomOrigin(CGRect(x: x - pinSize / 2, y: y - pinSize / 2, width: pinSize, height: pinSize)))
        context.setStrokeColor(OverlayInk.white.cgColor)
        context.setLineWidth(pinSize * 0.14)
        context.strokeEllipse(in: bottomOrigin(CGRect(x: x - pinSize / 2, y: y - pinSize / 2, width: pinSize, height: pinSize)))
        text(caption, in: CGRect(x: box.minX, y: map.maxY + padding * 1.8, width: box.width, height: nameHeight),
             preferred: nameHeight * 0.77, font: "AvenirNext-DemiBold")
    }

    private func text(_ value: String, in box: CGRect, preferred: CGFloat, font: String, maxLines: Int = 1) {
        let clean = value.split(whereSeparator: \.isNewline).joined(separator: " ")
        guard !clean.isEmpty, box.width > 0, box.height > 0 else { return }
        var size = min(preferred, box.height)
        for attempt in 0..<18 {
            let face = CTFontCreateWithName(font as CFString, size, nil)
            let attrs: [NSAttributedString.Key: Any] = [
                NSAttributedString.Key(kCTFontAttributeName as String): face,
                NSAttributedString.Key(kCTForegroundColorAttributeName as String): ink
            ]
            let string = NSAttributedString(string: clean, attributes: attrs)
            let typesetter = CTTypesetterCreateWithAttributedString(string)
            let leading = (CTFontGetAscent(face) + CTFontGetDescent(face)) * 1.03
            var lines: [CTLine] = []
            var offset = 0
            while offset < string.length && lines.count < maxLines {
                let step = max(1, CTTypesetterSuggestLineBreak(typesetter, offset, box.width))
                lines.append(CTTypesetterCreateLine(typesetter, CFRange(location: offset, length: step)))
                offset += step
            }
            let fits = offset >= string.length && CGFloat(lines.count) * leading <= box.height
            if fits || attempt == 17 {
                if !fits {
                    let token = CTLineCreateWithAttributedString(NSAttributedString(string: "…", attributes: attrs))
                    let full = CTLineCreateWithAttributedString(string)
                    lines = [CTLineCreateTruncatedLine(full, box.width, .end, token) ?? token]
                }
                context.saveGState()
                if config.shadow {
                    let dark = (config.ink.red + config.ink.green + config.ink.blue) > 1.1
                    context.setShadow(offset: CGSize(width: 0, height: -size * 0.055), blur: size * 0.13,
                                      color: CGColor(gray: dark ? 0 : 1, alpha: dark ? 0.78 : 0.55))
                }
                for (index, line) in lines.enumerated() {
                    let width = CTLineGetTypographicBounds(line, nil, nil, nil)
                    let top = box.midY - CGFloat(lines.count) * leading / 2 + CGFloat(index) * leading
                    context.textMatrix = .identity
                    context.textPosition = CGPoint(x: box.midX - width / 2, y: self.size.height - top - CTFontGetAscent(face))
                    CTLineDraw(line, context)
                }
                context.restoreGState()
                return
            }
            size *= 0.87
        }
    }

    private func bottomOrigin(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: size.height - rect.maxY, width: rect.width, height: rect.height)
    }
}
