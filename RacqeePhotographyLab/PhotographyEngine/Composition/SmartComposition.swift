import CoreGraphics

enum SmartComposition {
    static func crop(for settings: CreativeConfiguration, source: CGRect, subject: DetectedPlayer) -> SourceCrop? {
        let width = Int(source.width)
        let height = Int(source.height)
        let fixedRatio = settings.ratio.units
        let ratio = fixedRatio.map { CGFloat($0.width) / CGFloat($0.height) } ?? source.width / source.height
        let maximumHeight = min(CGFloat(height), CGFloat(width) / ratio)
        let frame = subject.bounds
        let action = subject.actionBounds
        let shortEdgeFloor = min(720, min(width, height))
        let qualityHeight = CGFloat(shortEdgeFloor) / min(1, ratio)

        let aim: CGFloat
        let areaFloor: CGFloat
        let playerPlacement: CGFloat
        switch settings.framing {
        case .original: return nil
        case .wide:
            aim = maximumHeight
            areaFloor = 0.42
            playerPlacement = 0.39
        case .balanced:
            aim = max(frame.height / 0.48, maximumHeight * 0.76)
            areaFloor = 0.30
            playerPlacement = 0.44
        case .closeUp:
            aim = frame.height / 0.72
            // With sparse landmarks keep more court context around the estimated swing.
            areaFloor = subject.posePoints >= 7 ? 0.17 : 0.22
            playerPlacement = 0.48
        }

        let coverageHeight = max(action.height + 1, (action.width + 1) / ratio)
        let areaHeight = (source.width * source.height * areaFloor / ratio).squareRoot()
        let minimumHeight = max(coverageHeight, qualityHeight, areaHeight)
        guard minimumHeight <= maximumHeight + 0.01 else { return nil }
        let wantedHeight = min(maximumHeight, max(aim, minimumHeight))

        let cropWidth: Int
        let cropHeight: Int
        if let fixedRatio {
            let units = min(width / fixedRatio.width, height / fixedRatio.height,
                            Int((wantedHeight / CGFloat(fixedRatio.height)).rounded(.up)))
            cropWidth = units * fixedRatio.width
            cropHeight = units * fixedRatio.height
        } else {
            cropHeight = min(height, Int(wantedHeight.rounded(.up)))
            cropWidth = min(width, Int((CGFloat(cropHeight) * ratio).rounded()))
        }
        guard min(cropWidth, cropHeight) >= shortEdgeFloor,
              Double(cropWidth) * Double(cropHeight) >= Double(width) * Double(height) * Double(areaFloor) - Double(max(width, height) * 16)
        else { return nil }

        // Move toward the swing while constraining nudges to keep the protected region in frame.
        let left = position(frame.midX * 0.65 + action.midX * 0.35 - CGFloat(cropWidth) / 2,
                            length: cropWidth, sourceLength: width, protectedMin: action.minX, protectedMax: action.maxX,
                            nudge: settings.horizontalPosition)
        let bottom = position(frame.midY - CGFloat(cropHeight) * playerPlacement, length: cropHeight, sourceLength: height,
                              protectedMin: action.minY, protectedMax: action.maxY, nudge: settings.verticalPosition)
        guard let left, let bottom else { return nil }
        return SourceCrop(x: left, y: height - bottom - cropHeight, width: cropWidth, height: cropHeight)
    }

    /// Covers a fixed editorial cell with the largest crop, then applies the user's grid positioning.
    static func coverCrop(in size: CGSize, aspect: CGFloat, action: CGRect?, position: StudioPosition) -> SourceCrop {
        let zoom = min(2, max(1, position.zoom))
        let width = max(1, Int((min(size.width, size.height * aspect) / zoom).rounded(.down)))
        let height = max(1, min(Int(size.height), Int((CGFloat(width) / aspect).rounded())))
        let maxX = Int(size.width) - width
        let maxY = Int(size.height) - height
        let preferredX = (action?.midX ?? size.width / 2) - CGFloat(width) / 2
        let preferredY = (action?.midY ?? size.height / 2) - CGFloat(height) / 2
        let x = nudge(preferredX, within: 0...maxX, by: position.panX)
        let y = nudge(preferredY, within: 0...maxY, by: -position.panY)
        return SourceCrop(x: x, y: maxY - y, width: width, height: height)
    }

    private static func position(_ preferred: CGFloat, length: Int, sourceLength: Int,
                                 protectedMin: CGFloat, protectedMax: CGFloat, nudge: Double) -> Int? {
        let low = max(0, Int(ceil(protectedMax)) - length)
        let high = min(sourceLength - length, Int(floor(protectedMin)))
        guard high >= low else { return nil }
        return Self.nudge(preferred, within: low...high, by: nudge)
    }

    private static func nudge(_ preferred: CGFloat, within bounds: ClosedRange<Int>, by amount: Double) -> Int {
        let center = min(bounds.upperBound, max(bounds.lowerBound, Int(preferred.rounded())))
        let travel = amount >= 0 ? bounds.upperBound - center : center - bounds.lowerBound
        return center + Int((Double(travel) * amount).rounded())
    }
}
