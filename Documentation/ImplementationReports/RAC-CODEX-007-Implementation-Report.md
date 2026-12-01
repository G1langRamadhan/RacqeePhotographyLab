# RAC-CODEX-007 v1.0 · Share-ready Photography Studio

1 December 2026

## Implementation status

Creative Studio is implemented for LAB-DEV-025 and LAB-DEV-026 with the commissioned editorial grid. **Create** in the Photo Library opens Court Story. **Create** in the Lab opens Frames with the current photo and its active edit. Device acceptance remains pending.

| Category | Implemented |
| --- | --- |
| Photo Grid | Court Story places two portraits above a landscape close-up. Game Day reverses the hierarchy with a landscape hero above two portraits. Contact Sheet uses four photos in a 2 × 2 layout. Grid positions support replacement, swapping, subject-aware crop, horizontal and vertical repositioning, and zoom. A shared Signature Look can override the individual looks. |
| Activity | Session Card reserves a separate statistics panel. Activity Editorial uses a publication-style heading and a smaller stats band. Duration, captured moments, and detected forehand and backhand values are editable. The canvas marks populated sample values **DEMO DATA** and omits blank fields. |
| Frames | Gallery, Film and Editorial frames provide light and dark palettes, optional date, court, title and Racqee wordmark, plus optional film markings. No Frame fills the canvas edge to edge using a centered crop when the ratios differ. |

The repository contained the benchmark photographs. Court Story follows the written reference layout. Typography and colors use system fonts and Racqee's own visual identity.

## Rendering and export

One Core Graphics and Core Text layout supplies the preview and the final raster. The three output sizes are 2160 × 2700, 2160 × 3840 and 2160 × 2160. Each photo uses its current Lab edit before placement. Grid crops reuse Vision analysis and Smart Composition positioning, with a centered fallback and a warning for potential action-area loss. The app flags enlargements above 1.2× and scales photos uniformly.

The existing export sheet prepares JPEG or PNG, displays the encoded preview, and supports Save to Photos and the system Share Sheet. It freezes the Studio preview's edits and crops and reopens the originals for the final canvas. Experiment JSON records the template and canvas, ordered source IDs and checksums, effective edits, crop and placement rectangles, activity values and warnings.

## Important files

- `Models/StudioConfiguration.swift` defines templates, captions, demo activity and render records.
- `CreativeStudio/StudioLayout.swift`, `StudioCanvasDrawing.swift` and `StudioRenderer.swift` build the layouts and composite the photos.
- `Features/CreativeStudio/` implements the workspace and photo chooser. The Photo Library and Lab expose **Create**.
- `PhotographyEngine/Composition/SmartComposition.swift`, the shared renderer, and `PhotoExportService.swift` connect subject positioning and export.

## Build and review

The Debug application build passed for the generic iOS Simulator destination using Xcode 26.6. Swift 6 and the iOS 17.0 minimum are retained. The successful build reported the existing Core Image grain kernel deprecation and App Intents metadata extraction warnings.

A local macOS review rendered and visually inspected previews for all eight templates. Court Story and Session Card also produced 2160 × 2700 PNG canvases. Both activity layouts visibly labeled the demo values. One Court Story close-up flagged potential loss of part of the protected action region. All six bundled originals matched the SHA-256 manifest. Automated regression testing was deferred as requested and the existing tests were preserved.

Lab edits are retained in memory for the current app session. Fixed grid cells can still trim rackets or limbs when a source does not fit. Physical-iPhone checks remain for photo selection, crop adjustments, JPEG and PNG appearance, Photos permissions and sharing.
