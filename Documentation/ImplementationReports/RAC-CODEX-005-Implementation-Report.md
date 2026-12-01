# RAC-CODEX-005 v1.0 · Rapid Signature Looks Exploration

28 November 2026

## Status

Six experimental looks are implemented for benchmarks and supported imports. The Lab Workspace provides a horizontal strip with seven thumbnails rendered from the open photo, including Original. Thumbnails show the full look on the original photo, use the shared renderer at up to 144 px, and are cached for the current source. The art direction follows RAC-ART-001 §§7–8 and the canonical IDs in RAC-PRD-001 and RAC-TECH-001.

## Initial recipes

All recipes are version 1. Curve values below are outputs for the input anchors 0, 0.25, 0.50, 0.75 and 1. Adjustments omitted from a recipe use neutral values.

| Look | Intent and starting parameters |
| --- | --- |
| **Classic · LOOK-001** | Natural sports finish. Exposure +0.11 EV, contrast 1.025, highlights −0.12, shadows +0.12, saturation 1.02, sharpness 0.07. |
| **Cinema · LOOK-002** | Muted editorial color, cool shadows and warmer highlights. Exposure −0.10 EV, saturation 0.83. Curve [0.007, 0.194, 0.456, 0.768, 0.973]. Channel polynomial coefficients for x, x² and x³ are R (0.87, 0.25, −0.11), G (1.05, −0.06, 0.01) and B (1.18, −0.22, 0.025). |
| **Vintage · LOOK-003** | Warm, faded print. Saturation 0.67, temperature shift +440 K. Curve [0.063, 0.295, 0.525, 0.731, 0.931]. |
| **Noir · LOOK-004** | Monochrome with defined shadows and highlights. RGB mixer weights (0.36, 0.54, 0.10), sharpness 0.11. Curve [0.003, 0.177, 0.471, 0.805, 0.992]. |
| **Summer · LOOK-005** | Bright and airy with open shadows. Exposure +0.25 EV, saturation 0.93, vibrance 0.22, temperature shift +180 K. Curve [0.025, 0.326, 0.565, 0.790, 0.975]. |
| **Impact · LOOK-006** | Strong tonal separation with richer color and sharper detail. Exposure +0.03 EV, saturation 1.14, vibrance 0.14, sharpness 0.27. Curve [0.004, 0.183, 0.522, 0.817, 0.981]. |

## Processing and export

The shared pipeline runs Auto Enhance, manual adjustments and then the Look in extended linear sRGB. Original and 0% bypass the Look stage. At 100% the full recipe applies. Intermediate settings use a Core Image dissolve between the pre-look and fully styled images. The slider starts at 100% and retains its value while switching looks. Auto Enhance starts off and can be used with a look. [Apple Core Image Filter Reference](https://developer.apple.com/library/archive/documentation/GraphicsImaging/Reference/CoreImageFilterReference/)

JPEG and PNG use the same pipeline at native resolution. Benchmark experiment JSON captures the look ID, version, normalized intensity and resolved recipe along with the manual edit and enhancement. Versioned look identifiers and intensity appear in filenames for selected looks. Edit schema 4 / engine 1.3 reads earlier schemas with Original selected and preserves their supported edits.

## Important files

- Added `Models/LookConfiguration.swift`, `PhotographyEngine/Looks/LookDefinition.swift`, `LookProcessor.swift` and `Features/LabWorkspace/SignatureLookPicker.swift`.
- Updated the edit configuration, shared renderer and normalizer, Lab Workspace, export preview and export diagnostics. No files were removed.

## Build and verification

The Debug build passed for the iPhone 17 Pro simulator on iOS 26.5 using Xcode 26.6. The build logged only the App Intents metadata extraction warning. All six workspace and bundled benchmark files matched their baseline SHA-256 hashes. Swift 6 and the iOS 17.0 minimum remain in use. Existing tests were preserved and automated regression testing was deferred as requested.

Physical-iPhone verification of visual distinctness, preview-to-export matching and rapid switching is pending. Summer and Impact need representative outdoor photos. This sprint brought the six looks into one exploration pass and deferred raw parameter editing in the app. The recipes are centralized for refinement after device review.
