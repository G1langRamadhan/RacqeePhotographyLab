# RAC-CODEX-003 v1.0 · Basic Adjustment Engine & Workspace

Sprint 03 · Phase 02 · 28 November 2026

## Task information

| Task | Status |
| --- | --- |
| LAB-DEV-007 · Basic Adjustment Engine | Implemented, awaiting functional and photographic QA |
| LAB-DEV-008 · Adjustment Workspace & Comparison | Implemented, awaiting functional QA |

The scope follows RAC-PRD-001, RAC-ART-001, RAC-TECH-001 §08 and RAC-DEV-001 tasks 007–008. It builds on the processing workflow documented in the [Sprint 02 report](RAC-CODEX-002-Implementation-Report.md).

## Implemented capabilities and technical decisions

The engine runs the following order. Each neutral stage is skipped. A fully neutral preview uses the same rendered image as the original comparison. Changes apply once to the managed original through the shared extended-linear-sRGB context, with SDR sRGB output. [Apple Core Image Filter Reference](https://developer.apple.com/library/archive/documentation/GraphicsImaging/Reference/CoreImageFilterReference/)

| Order | Control and neutral value | Mapping |
| --- | --- | --- |
| 1 | Exposure, 0 EV | `CIExposureAdjust` uses −2 to +2 EV. |
| 2 | Temperature, 0 K shift. Tint, 0. | `CITemperatureAndTint` adapts from a nominal 6500 K source plus the relative ±1500 K shift to a 6500 K target with ±50 tint units. |
| 3 | Highlights, 0. Shadows, 0. | `CIToneCurve` moves the 0.75 and 0.25 anchors by up to ±0.10 from the respective logical ±1 controls. Black, midtone and white anchors stay fixed. Positive values lift their region and negative values lower it. |
| 4 | Brightness, 0. Contrast, 1. | `CIColorControls` applies brightness ±0.25 and contrast 0.5–1.5 with native saturation set to 1. |
| 5 | Saturation, 1. Vibrance, 0. | A second `CIColorControls` applies saturation 0–2 with neutral brightness and contrast. `CIVibrance` then applies −1 to +1. |
| 6 | Sharpness, 0. | `CISharpenLuminance` uses strength 0–1. Radius is the native long edge divided by 1600, clamped to 1–8 px. The filter samples clamped edges and returns the original extent. |
| 7 | Vignette, 0. | `CIVignette` uses native radius 1 and a strength of three times the logical 0–1 value. The effect uses the native frame before either preview is scaled. |

Configuration writes clamp finite values to their ranges and use the control's neutral value for non-finite inputs. Schema 2 and engine 1.1 encode all eleven values. Reading a schema 1 / engine 1.0 record carries over exposure and defaults the ten added controls to neutral. Unsupported version combinations fail decoding.

The workspace keeps the comparison visible beside or above the Light, Color and Detail sections. Each slider shows its value and has a reset. Reset All Adjustments restores the full neutral configuration. Comparison uses the same framing and keeps the edit state. Preview scheduling retains the 80 ms drag debounce, 1280 px interactive cap, 2048 px settled cap and latest-request check.

JPEG and PNG take the frozen edit through the same pipeline at oriented native resolution. The export screen lists the active values. The existing benchmark JSON snapshot records all eleven. Applying spatial filters before preview resizing keeps the same source-relative radius and frame across render modes.

## Important files

- Created `PhotographyEngine/Adjustments/AdjustmentProcessor.swift`.
- Updated `Models/EditConfiguration.swift`, `PhotographyEngine/Core/PhotographyEngine.swift` and `PhotographyEngine/Rendering/ImageRenderService.swift`.
- Updated `Features/LabWorkspace/LabWorkspaceView.swift`, `LabWorkspaceViewModel.swift`, `Features/ExportPreview/ExportPreviewView.swift` and `Services/PhotoExport/PhotoExportService.swift`.

Source paths are relative to the app directory. No files were removed.

## Build, acceptance and deviations

| Check | Status |
| --- | --- |
| Application compilation | Passed. Debug, iPhone 17 Pro simulator on iOS 26.5, arm64, Xcode 26.6. The build logged an App Intents metadata extraction warning. Swift 6 and the iOS 17.0 minimum are retained. |
| Source integrity and processing separation | Workspace and bundle SHA-256 hashes matched for all six benchmarks. Source inspection confirmed the engine has no SwiftUI dependency. |
| Individual and combined adjustments, identity, reset and comparison | Awaiting manual verification. Filter strength and display color need physical-device review. |
| Responsive rendering and latest-request behavior | Awaiting manual verification. Sharpening runs in native coordinates and its performance on large imported photos is unmeasured. |
| Full-resolution export, matching previews and Phase 01 regression | Awaiting manual verification. |
| Automated QA | Deferred under RAC-CODEX-003 §6. Existing tests were preserved. This is a deviation from the automated testing requirements in LAB-DEV-007. |

## Manual QA checklist

1. Open **Jessey 01.jpg → Open Lab**. Compare Original and Processed with neutral settings. Move each slider through minimum, neutral and maximum. In particular, check both signs of Highlights and Shadows, and both directions of Temperature and Tint.
2. Combine Light, Color and Detail values. Switch between Original, Processed and Side by side, then hold to compare. Check framing, release behavior and numeric values. Reset one control, then reset all and compare against the original.
3. Scrub several sliders quickly, release, and open another benchmark and a previously imported image. Check that each preview settles on its current edit and photo. Repeat with Sharpness active on a large source.
4. Apply several non-neutral controls and prepare both JPEG and PNG. Compare the encoded previews with the Lab, then save to Photos and share to Files. Inspect the benchmark output at 3024 × 4032, its sRGB profile, the experiment JSON values, and the original file checksums. Verify the PhotosPicker workflow with an imported photo.

## Recommended next action

Run the checklist on a physical iPhone and submit the results and sample exports to the Technical Lead.
