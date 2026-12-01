# RAC-CODEX-004 v1.0 · Auto Enhancement

Sprint 04 · Phase 02 · 28 November 2026

## Task information

**LAB-DEV-009 · Auto Enhancement.** Both experimental algorithms are implemented. Functional and photographic validation is pending. The implementation follows RAC-PRD-001 §6.3, RAC-ART-001 §6, RAC-TECH-001 §9 and RAC-DEV-001 LAB-DEV-009. The previously reported Sprint 03 QA is the baseline for regression review.

## Implemented capabilities

Auto Enhance starts off. The workspace offers one algorithm at a time, shows processing status, and exposes the resolved adjustments or Apple filter inputs. Switching or disabling enhancement preserves the manual sliders. To return to the unprocessed image, turn off Auto Enhance and choose **Reset All Adjustments**. The existing comparison modes remain available throughout.

The pipeline applies enhancement to the normalized original before the manual adjustments, then renders through the existing extended-linear-sRGB context with SDR sRGB output. Preview scheduling, size limits and latest-request rejection remain in use. Export freezes the current preview's resolved enhancement and manual edit, then reopens and verifies the original for native-resolution JPEG or PNG rendering. The encoded preview and benchmark JSON report the result of the export render. If enhancement fails, manual processing continues and the workspace or export shows the failure.

## Technical decisions

**Apple Native v1** asks Core Image for photo enhancement with cropping, leveling and red-eye correction disabled. An empty feature list suppresses automatic feature discovery. The allowlist is `CIHighlightShadowAdjust`, `CIToneCurve` and `CIVibrance`. The service records each accepted filter's name and finite scalar or vector inputs in order. It rebuilds the chain from those values and checks that every output has the original extent. Diagnostics distinguish a filter that was skipped from an algorithm that was applied or recommended no change. Filter recommendations and results can vary with the OS and source. The snapshot includes the OS version. [Apple Core Image automatic enhancement](https://developer.apple.com/documentation/coreimage/ciimage/autoadjustmentfilters%28options%3A%29)

**Racqee Controlled v1** uses a Lanczos sample of the normalized original, up to 256 px on the long edge. It analyzes opaque pixels only and requires at least 32 samples. It builds a 256-bin linear-sRGB luminance histogram and records P10, P50, P90, P99 and the fractions below 0.035 luminance, at or above 0.95 luminance, and with any RGB channel at or above 254/255 in the sample.

| Correction | Experimental mapping |
| --- | --- |
| Exposure | Move toward 0.18 median luminance using 32% of the estimated EV difference, limited to ±0.30 EV with a 0.04 EV deadband. Positive EV respects P99 headroom to 0.96 and is capped at +0.10 EV if near-white or clipped-channel pixels reach 0.5% or 2.5% respectively. |
| Shadows | If P10 is below 0.06, lift according to the shadow fraction above 12%, at 0.85 times that excess up to +0.24. |
| Highlights | Lower by up to 0.24 using 0.65 × (P90 − 0.67) plus 0.70 × the near-white fraction. Positive correction is suppressed. |
| Contrast | For P10 ≥ 0.015, P99 ≤ 0.87 and clipped-channel pixels below 2.5%, add 25% of the P90−P10 span shortfall below 0.34, up to a contrast value of 1.06. |
| White balance | Consider midtone near-neutral samples in all four quadrants. Each needs at least 12 candidates and 8% coverage among its opaque pixels. Mean red–blue differences must share a sign, exceed 0.015 in magnitude and agree within 0.025. Apply −3000 K per unit of bias, capped at ±180 K. Tint, saturation, vibrance, sharpness and vignette stay neutral. |

Completed recipes and relevant analysis are cached in memory by source SHA-256, algorithm ID and version, for up to 16 entries. Filter objects are recreated on demand. The sample and automatic recipe are independent of slider values and preview resolution. Edit schema 3 / engine 1.2 stores the enhancement toggle, algorithm and version. Schemas 1 / 1.0 and 2 / 1.1 retain their supported manual edits and open with enhancement off. Benchmark JSON adds the applied status, resolved recipe, analysis where applicable, and warnings alongside the manual edit.

## Important files

- Added `Models/EnhancementConfiguration.swift`, `PhotographyEngine/Enhancement/AutoEnhancementService.swift`, `ImageStatisticsAnalyzer.swift` and `Features/LabWorkspace/EnhancementDiagnosticsView.swift`.
- Updated `Models/EditConfiguration.swift`, `PhotographyEngine/Core/PhotographyEngine.swift`, `PhotographyEngine/Rendering/RenderRequest.swift` and `ImageRenderService.swift`.
- Updated the Lab Workspace, `ExportPreviewView.swift` and `PhotoExportService.swift`. No files were removed.

## Build, testing and acceptance

The Debug application build succeeded for the iPhone 17 Pro simulator on iOS 26.5 (arm64), using Xcode 26.6 (17F113). The build logged a skipped App Intents metadata extraction warning. Swift 6 and the iOS 17.0 minimum are retained.

The six benchmark sources and bundled copies matched the SHA-256 manifest. Source inspection confirmed that enhancement runs in the engine, independent of SwiftUI. Runtime acceptance for both algorithms, source composition, edit independence, comparison, import, export and legacy behavior remains unverified. Automated testing was deferred per RAC-CODEX-004 §9. Existing tests were preserved. The final algorithm remains open pending all-six benchmark review under LAB-DEV-009.

## Manual verification

1. On a physical iPhone, open each of the six benchmarks and a supported import in **Open Lab**. Confirm Auto Enhance starts off. With the manual sliders neutral, enable Apple Native, then Racqee Controlled. Compare with Original using the segment, side-by-side and press-and-hold. Inspect the details for each algorithm and check framing, court colors, skin tones, shadows and highlights.
2. Make visible manual edits, switch algorithms quickly, and turn Auto Enhance off. Confirm the sliders retain their values and the settled preview reflects the latest edit. Reset a single slider, then all manual adjustments, and compare the neutral image with Original.
3. Prepare JPEG and PNG from each algorithm with one manual edit. Compare the encoded preview with the Lab, save and share through the existing flows, and verify that a benchmark exports at 3024 × 4032. Check the experiment JSON for the toggle, version, parameters or filters, analysis, manual adjustments and warnings. Compare the benchmark SHA-256 before and after.
4. Try Racqee Controlled on a largely transparent PNG with too few opaque pixels to analyze. Verify that a failure is reported, a manual adjustment can still render, and the exported result identifies the fallback.

## Known limitations and deviations

Controlled color correction uses global statistics, so court surfaces and strong color casts still require photographic judgment. Sampled clipping measures the SDR preview data and cannot establish whether the original camera retained highlight detail. Apple Native settings can be inspected and reused within the current render session, with cross-OS reproduction unverified. Device performance and visual quality remain pending. The requested automated testing deferral is the testing strategy deviation.

## Recommended next action

Compare both algorithms on all six benchmarks and submit the paired previews, exported examples and diagnostic records to the Technical Lead for algorithm selection.
