import CoreGraphics
import Foundation

enum StudioCategory: String, CaseIterable, Identifiable {
    case frames = "Frames"
    case activity = "Activity"
    case photoGrid = "Photo Grid"

    var id: Self { self }
    var defaultTemplate: StudioTemplate {
        switch self {
        case .frames: .gallery
        case .activity: .sessionCard
        case .photoGrid: .courtStory
        }
    }
}

enum StudioTemplate: String, Codable, CaseIterable, Identifiable, Sendable {
    case noFrame = "FRAME-000"
    case gallery = "FRAME-001"
    case film = "FRAME-002"
    case editorial = "FRAME-004"
    case sessionCard = "STUDIO-ACT-001"
    case activityEditorial = "STUDIO-ACT-002"
    case courtStory = "STUDIO-GRID-001"
    case gameDay = "STUDIO-GRID-002"
    case contactSheet = "FRAME-006"

    var id: Self { self }

    var title: String {
        switch self {
        case .noFrame: "No Frame"
        case .gallery: "Gallery Frame"
        case .film: "Film Frame"
        case .editorial: "Editorial Frame"
        case .sessionCard: "Session Card"
        case .activityEditorial: "Activity Editorial"
        case .courtStory: "Court Story"
        case .gameDay: "Game Day"
        case .contactSheet: "Contact Sheet"
        }
    }

    var category: StudioCategory {
        switch self {
        case .noFrame, .gallery, .film, .editorial: .frames
        case .sessionCard, .activityEditorial: .activity
        case .courtStory, .gameDay, .contactSheet: .photoGrid
        }
    }

    var photoCount: Int {
        switch category {
        case .photoGrid: self == .contactSheet ? 4 : 3
        case .frames, .activity: 1
        }
    }

    func slotTitle(at index: Int) -> String {
        switch self {
        case .courtStory: ["Top left · Wide shot", "Top right · Medium shot", "Bottom · Close-up"][index]
        case .gameDay: ["Hero", "Bottom left", "Bottom right"][index]
        case .contactSheet: ["Top left", "Top right", "Bottom left", "Bottom right"][index]
        default: "Photograph"
        }
    }
}

enum StudioCanvas: String, Codable, CaseIterable, Identifiable, Sendable {
    case feed = "4:5"
    case story = "9:16"
    case square = "1:1"

    var id: Self { self }

    var title: String {
        switch self {
        case .feed: "4:5 · Feed"
        case .story: "9:16 · Story"
        case .square: "1:1 · Square"
        }
    }

    var size: CGSize {
        switch self {
        case .feed: CGSize(width: 2160, height: 2700)
        case .story: CGSize(width: 2160, height: 3840)
        case .square: CGSize(width: 2160, height: 2160)
        }
    }
}

enum StudioPalette: String, Codable, CaseIterable, Identifiable, Sendable {
    case light = "Light"
    case dark = "Dark"

    var id: Self { self }
}

struct StudioCaption: Codable, Equatable, Sendable {
    var title = ""
    var date: Date?
    var court = ""
    var showBrand = true

    var visibleTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    var visibleCourt: String { court.trimmingCharacters(in: .whitespacesAndNewlines) }
    var hasContent: Bool { !visibleTitle.isEmpty || date != nil || !visibleCourt.isEmpty || showBrand }

    var details: String {
        [date?.formatted(date: .abbreviated, time: .omitted), visibleCourt.isEmpty ? nil : visibleCourt]
            .compactMap { $0 }.joined(separator: "  ·  ")
    }
}

struct DemoTennisActivity: Codable, Equatable, Sendable {
    let dataSource: String
    var durationMinutes: Int?
    var capturedMoments: Int?
    var detectedForehands: Int?
    var detectedBackhands: Int?

    init(durationMinutes: Int? = nil, capturedMoments: Int? = nil, detectedForehands: Int? = nil,
         detectedBackhands: Int? = nil) {
        dataSource = "demo"
        self.durationMinutes = durationMinutes
        self.capturedMoments = capturedMoments
        self.detectedForehands = detectedForehands
        self.detectedBackhands = detectedBackhands
    }

    var fields: [(label: String, value: String)] {
        [(durationMinutes.map { "\($0) min" }, "Session duration"),
         (capturedMoments.map { String($0) }, "Moments captured"),
         (detectedForehands.map { String($0) }, "Detected forehands"),
         (detectedBackhands.map { String($0) }, "Detected backhands")]
            .compactMap { field, label in field.map { (label, $0) } }
    }

    static var sample: Self {
        Self(durationMinutes: 52, capturedMoments: 14, detectedForehands: 26, detectedBackhands: 18)
    }
}

struct StudioConfiguration: Codable, Equatable, Sendable {
    var template: StudioTemplate
    var canvas: StudioCanvas = .feed
    var palette: StudioPalette = .light
    var caption = StudioCaption()
    var activity: DemoTennisActivity?
    var showFilmMarkings = true
    var sharedLook: SignatureLook?
}

struct StudioPosition: Codable, Equatable, Sendable {
    var panX = 0.0
    var panY = 0.0
    var zoom = 1.0
}

struct StudioPhoto: Equatable, Sendable {
    let asset: PhotoAsset
    let source: URL
    let edit: EditConfiguration
    let position: StudioPosition
}

struct StudioPhotoRecord: Codable, Sendable {
    let assetID: String
    let sourceChecksum: String
    let edit: EditConfiguration
    let position: StudioPosition
    let enhancement: EnhancementResult
    let creative: CreativeResolution
    let placementCrop: SourceCrop
    let canvasCell: SourceCrop
    let subjectCentered: Bool
}

struct StudioRequest: Equatable, Sendable {
    let configuration: StudioConfiguration
    let photos: [StudioPhoto]
}
