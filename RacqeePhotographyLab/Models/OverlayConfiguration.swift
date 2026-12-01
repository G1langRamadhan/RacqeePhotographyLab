import CoreGraphics
import Foundation

enum OverlayCategory: String, CaseIterable, Identifiable, Sendable {
    case stats = "Stats", headline = "Headline", depth = "Depth"
    var id: Self { self }
}

enum OverlayTemplate: String, CaseIterable, Codable, Identifiable, Sendable {
    case none = "RAC-OVR-000"
    case courtMap = "RAC-OVR-001"
    case sessionFive = "RAC-OVR-002"
    case verticalStats = "RAC-OVR-003"
    case headlineBold = "RAC-OVR-004"
    case headlineEditorial = "RAC-OVR-005"
    case depthBold = "RAC-OVR-006"
    case depthEditorial = "RAC-OVR-007"

    var id: Self { self }

    var title: String {
        switch self {
        case .none: "None"
        case .courtMap: "Court Map"
        case .sessionFive: "Session Five"
        case .verticalStats: "Vertical Stats"
        case .headlineBold: "Sports Headline Bold"
        case .headlineEditorial: "Sports Headline Editorial"
        case .depthBold: "Depth Typography Bold"
        case .depthEditorial: "Depth Typography Editorial"
        }
    }

    var category: OverlayCategory? {
        switch self {
        case .none: nil
        case .courtMap, .sessionFive, .verticalStats: .stats
        case .headlineBold, .headlineEditorial: .headline
        case .depthBold, .depthEditorial: .depth
        }
    }
}

enum OverlayCanvas: String, CaseIterable, Codable, Identifiable, Sendable {
    case original = "Original"
    case square = "1:1"
    case feed = "4:5"
    case story = "9:16"

    var id: Self { self }

    func size(for asset: PhotoAsset) -> CGSize {
        switch self {
        case .square: return CGSize(width: 2160, height: 2160)
        case .feed: return CGSize(width: 2160, height: 2700)
        case .story: return CGSize(width: 2160, height: 3840)
        case .original:
            let display = asset.displayDimensions
            let scale = min(1, 3840 / Double(max(display.width, display.height)))
            return CGSize(width: max(1, (Double(display.width) * scale).rounded()),
                          height: max(1, (Double(display.height) * scale).rounded()))
        }
    }

    func limitedSize(nominal: CGSize, crop: SourceCrop) -> CGSize {
        let ratio = min(1, Double(crop.width) * 1.2 / nominal.width, Double(crop.height) * 1.2 / nominal.height)
        if ratio == 1 { return nominal }
        switch self {
        case .original:
            return CGSize(width: max(1, (nominal.width * ratio).rounded(.down)),
                          height: max(1, (nominal.height * ratio).rounded(.down)))
        case .square, .feed, .story:
            let units = self == .square ? (1, 1) : self == .feed ? (4, 5) : (9, 16)
            let count = max(1, Int((nominal.width * ratio / Double(units.0)).rounded(.down)))
            return CGSize(width: units.0 * count, height: units.1 * count)
        }
    }

}

struct OverlayCourt: Codable, Equatable, Sendable {
    var name: String
    let latitude: Double
    let longitude: Double
}

struct TennisActivityData: Codable, Equatable, Sendable {
    var detectedForehands: Int?
    var detectedBackhands: Int?
    var averageBPM: Int?
    var durationMinutes: Int?
    var calories: Int?
    var sessionDate = ""
    var court: OverlayCourt?

    // The prototype's only source is explicitly editable demonstration data.
    static let sample = Self(detectedForehands: 345, detectedBackhands: 121, averageBPM: 129,
                             durationMinutes: 68, calories: 501)

    func showsDemoStatistics(in template: OverlayTemplate) -> Bool {
        guard template.category == .stats else { return false }
        return [detectedForehands, detectedBackhands, averageBPM, durationMinutes].contains { $0 != nil } ||
            (template != .courtMap && calories != nil)
    }

    var durationText: String? {
        durationMinutes.map { minutes in
            if minutes < 60 { return "\(minutes) min" }
            if minutes % 60 == 0 { return "\(minutes / 60) h" }
            return "\(minutes / 60) h \(String(format: "%02d", minutes % 60)) min"
        }
    }
}

enum OverlayFont: String, CaseIterable, Codable, Identifiable, Sendable {
    case avenir = "Avenir Next Heavy"
    case helvetica = "Helvetica Neue Bold"
    case bodoni = "Bodoni 72"
    case bodoniItalic = "Bodoni 72 Italic"

    var id: Self { self }

    var postScriptName: String {
        switch self {
        case .avenir: "AvenirNext-Heavy"
        case .helvetica: "HelveticaNeue-Bold"
        case .bodoni: "BodoniSvtyTwoITCTT-Book"
        case .bodoniItalic: "BodoniSvtyTwoITCTT-BookIta"
        }
    }
}

struct OverlayInk: Codable, Equatable, Sendable {
    var red: Double
    var green: Double
    var blue: Double

    static let white = Self(red: 1, green: 1, blue: 1)
    static let black = Self(red: 0, green: 0, blue: 0)
    static let ivory = Self(red: 0.98, green: 0.947, blue: 0.852)
    static let yellow = Self(red: 0.91, green: 0.99, blue: 0.35)
    static let green = Self(red: 0.07, green: 0.25, blue: 0.17)

    var cgColor: CGColor { CGColor(srgbRed: red, green: green, blue: blue, alpha: 1) }
}

struct OverlayTypography: Codable, Equatable, Sendable {
    var title: String
    var subtitle: String
    var date: String
    var location = ""
    var font: OverlayFont
    var titleSize = 1.0
    var subtitleSize = 1.0

    init(template: OverlayTemplate) {
        let bold = template == .headlineBold || template == .depthBold
        title = "TENNIS"
        subtitle = bold ? "TRAINING" : "ON COURT"
        date = template == .headlineBold ? "01 DECEMBER 2026" : ""
        font = bold ? .avenir : .bodoni
    }

    var metadata: String {
        [date, location].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }.joined(separator: "  /  ")
    }
}

struct OverlayPlacement: Codable, Equatable, Sendable {
    var x: Double
    var y: Double
    var scale = 1.0

    init(template: OverlayTemplate) {
        x = 0.5
        switch template {
        case .courtMap: y = 0.235
        case .sessionFive: y = 0.89
        case .verticalStats: y = 0.26
        default: y = 0.5
        }
    }
}

struct OverlayConfiguration: Codable, Equatable, Sendable {
    let template: OverlayTemplate
    var typography: OverlayTypography
    var placement: OverlayPlacement
    var ink: OverlayInk = .white
    var shadow = true
    var showBrand = false

    init(template: OverlayTemplate) {
        self.template = template
        typography = OverlayTypography(template: template)
        placement = OverlayPlacement(template: template)
    }
}

enum OverlayExportMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case photo = "Photo with Overlay"
    case transparent = "Transparent Overlay"
    var id: Self { self }
}

struct OverlayRequest: Equatable, Sendable {
    let photo: StudioPhoto
    let canvas: OverlayCanvas
    let cropPosition: StudioPosition
    let configuration: OverlayConfiguration
    let activity: TennisActivityData
}
