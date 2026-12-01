# RAC-CODEX-007 v1.1 · Photography Overlay Collection

1 December 2026

## Implementation status

**Create → Overlays** opens the collection with the selected photograph and its current Lab edit. The new templates draw directly over the photo. Frames, Photo Grid and the existing Activity cards remain accessible in Creative Studio.

| Category | Templates and controls |
| --- | --- |
| Stats | Court Map (RAC-OVR-001), Session Five (002) and Vertical Stats (003). The group moves and scales in normalized canvas coordinates. Each template supports reset, white or black text, shadow and optional branding. Editable sample values carry a visible **DEMO DATA** label. Empty statistics are omitted. |
| Headline | Sports Headline Bold (004) and Sports Headline Editorial (005). Both use a fixed upper anchor, text fitting, and optional date and location. The workspace flags potential overlap with the player. |
| Depth | Depth Typography Bold (006) and Depth Typography Editorial (007). Both use a fixed central anchor and the same typography controls. Vision person-instance segmentation is tried first, with validated semantic segmentation for a clear single player. |
| Bypass | None leaves the photograph and existing edits visible. |

The supplied attachment contained the written reference descriptions. The layouts follow those descriptions. The font picker previews native Avenir Next Heavy, Helvetica Neue Bold, Bodoni 72 and Bodoni 72 Italic. Avenir Next Heavy is the default for the bold templates because Montserrat font files were absent. Branding uses the temporary Racqee wordmark because an official logo asset was absent.

## Map and export

Court Map supports manual Apple Maps search, selection, pin adjustment and name confirmation. MapKit creates and caches one full snapshot in memory for the selected coordinates. Rendering preserves the snapshot edges and adds a marker and visible Apple Maps attribution. The same snapshot is used for preview and export. A failed snapshot shows a retry or remove option. Court Map can also be used with its statistics alone while no location is selected. No current-location permission is used. Live search, snapshot retrieval and attribution legibility remain to be checked on an iPhone. [Apple MapKit snapshots](https://developer.apple.com/documentation/mapkit/mkmapsnapshotter/snapshot)

Photo with Overlay exports JPEG or PNG from the edited source. Transparent Overlay exports only the overlay as RGBA PNG. Both use the same crop, dimensions and normalized geometry. Canvases support the source ratio, 1:1, 4:5 and 9:16. Export resolution is reduced when necessary to limit excessive enlargement. Depth subtracts the aligned player matte from the text layer, so the transparent PNG contains the visible text and the cutouts for that specific source and framing. A failed mask leaves the photo visible with an explanation and disables export for the selected depth template. Vision may omit rackets, balls and fine edges.

The shared export sheet supports Save to Photos, Save to Files and the native Share Sheet. Experiment JSON records the template/version, edits, crop, content, typography, branding, demo-data provenance, map selection and mask method. Image metadata carries no GPS coordinates.

## Important files

- `Models/OverlayConfiguration.swift` defines templates, canvases, typography, positioning and optional activity fields.
- `CreativeStudio/Overlays/OverlayRenderer.swift` and `OverlayDrawing.swift` resolve the crop and draw the photo and alpha outputs.
- `Features/Overlays/` contains the collection, overlay controls, and court picker with snapshot handling.
- The existing Studio, image renderer and export flow provide entry, subject analysis, Photos, Files and sharing.

## Build and verification

The Debug iOS Simulator build passed with Xcode 26.6, Swift 6 and an iOS 17.0 minimum. The build logged the existing Core Image grain initializer deprecation and App Intents metadata extraction warnings. All six bundled originals matched their baseline SHA-256 hashes. Existing XCTest and XCUITest files were preserved. Automated regression testing was deferred as requested.

The local macOS render produced all seven template previews on Jessey 01 with Court Map in its stats-only state. It also rendered the source ratio, square and story layouts and accepted a Vision person-instance mask for the depth templates. Session Five and Depth Typography Bold produced 2160 × 2700 RGBA exports with 97.8% and 91.8% fully transparent pixels, respectively. Both retained transparent corners and matched their photo composites in dimensions.

Physical-iPhone review remains pending for drag and pinch, live Court Map, mask edges, export destinations and alpha handling after sharing.
