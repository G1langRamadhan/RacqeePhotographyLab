# RAC-CODEX-002 v1.1 · Processing Foundation

Sprint 02 · Phase 01 · 28 November 2026

## Task information

| Task | Implementation status | Acceptance evidence |
| --- | --- | --- |
| LAB-DEV-004 · Core Photography Processing Pipeline | Implemented, awaiting functional QA | App compilation, source inspection and six on-disk benchmark checksums verified. Rendered orientation, color, neutral exposure and output pixels await manual verification. |
| LAB-DEV-005 · Initial Lab Workspace | Implemented, awaiting functional QA | App compilation verified. Benchmark and import navigation, exposure, comparison, reset, responsiveness and stale-result rejection await manual verification. |
| LAB-DEV-006 · Initial Image Export | Implemented, awaiting functional QA | App compilation and add-only usage description verified. Encoded output, Photos, Share Sheet, Save to Files and failure paths await manual verification. |

The assigned scope follows RAC-PRD-001 v1.0, RAC-ART-001 v1.0, RAC-TECH-001 v1.0 and RAC-DEV-001 v1.0.

## Implemented capabilities and technical decisions

- **Processing.** A shared Core Image context uses extended linear sRGB for processing and sRGB for output. Image I/O decodes the managed source into its encoded pixel axes and supplies its color space. Core Image applies the recorded EXIF orientation once and translates the oriented extent to the origin. The source checksum is checked when opening a preview session and when preparing each full-resolution export. Zero EV bypasses the filter. Other settings use `CIExposureAdjust` within −2 to +2 EV.
- **Color fallback.** A decoder-assigned default is accepted for untagged photos. When Image I/O supplies no color space, the fallback is sRGB. The engine requests the system SDR representation, including the SDR base for a detected gain map, and asks Core Image to tone-map any remaining HDR-tagged input. A source that fails SDR decoding surfaces a processing error.
- **Workspace.** Choose **Open Lab** from the existing photo detail screen, which still provides metadata and integrity information. The workspace shows original and processed views, side-by-side and hold-to-compare, numeric exposure, reset and actual preview dimensions. The rendering actor uses one source session and immutable requests. A drag uses an 80 ms debounce and a 1280 px long-edge cap. Releasing the slider requests a 2048 px preview. The view model only accepts the current request ID.
- **Export.** The workspace freezes the edit when opening Export. One export at a time renders at oriented native resolution through the same pipeline. Image I/O writes JPEG at 0.95 or PNG from the sRGB render, validates type and encoded dimensions, and generates the preview from the encoded file. The JPEG path composites potential transparency over white. PNG keeps alpha. Source metadata is excluded from encoding, including location. PhotoKit requests add-only permission on save. The activity sheet offers system sharing and Save to Files. Temporary files are released after their consumers finish and the preview closes.
- **Traceability.** The export result records source ID and SHA-256, schema and engine versions, exposure, format, dimensions, duration and warnings. Benchmark outputs use the asset ID, exposure, display ratio and unique revision in their filenames. A matching JSON snapshot is written atomically under Application Support at `RacqeePhotographyLab/Experiments`.

## Important files

| Change | Files |
| --- | --- |
| Created | `Models/EditConfiguration.swift` and `PhotographyEngine/` components for normalization, exposure and rendering |
| Created | `Features/LabWorkspace/`, `Features/ExportPreview/ExportPreviewView.swift` and `Services/PhotoExport/PhotoExportService.swift` |
| Modified | `PhotoDetailView.swift` adds the workspace link. `PhotoImageReader.swift` exposes the existing Image I/O source opener. `project.pbxproj` adds the add-only Photos usage description. |

App source paths are inside `RacqeePhotographyLab/`. No files were removed.

## Build and testing

The Debug app build passed on the iPhone 17 Pro simulator destination (iOS 26.5, arm64), using Xcode 26.6 (17F113) and Swift 6.3.3. The initial build encountered a Swift compiler crash while generating code for the exposure slider binding. Explicit closures resolved it. The successful build reported only the App Intents metadata extraction warning. The generated app declares add-only Photos access, and all six bundled photographs match their baseline SHA-256 digests.

The six benchmark files in the workspace match the approved SHA-256 manifest. Functional, physical-device, photography output and regression QA are pending. Automated tests were deferred per RAC-CODEX-002 §10, subject to Product Management approval. The Sprint 01 test files were preserved.

## Manual QA checklist

- Launch the app. Open each benchmark and one imported JPEG, PNG or HEIC through **Open Lab**. Compare orientation and framing with the corresponding photo detail. Check the imported photo’s own dimensions and color. For benchmarks, expect an upright 3024 × 4032 source.
- On Jessey 01, check 0, −1 and +1 EV, then both endpoints. Switch comparison modes and hold to view the original. Confirm the displayed EV is retained. Reset and compare at 0 EV. Drag rapidly, release and switch photos. Check that only the latest preview is displayed and the settled benchmark preview is 1536 × 2048.
- At a nonzero EV, prepare JPEG and PNG. Compare each encoded preview with the workspace. Save to Photos with add-only permission, deny access on a separate run, and share to Files. Open both exported formats externally. Verify 3024 × 4032 pixels for benchmarks, upright orientation, sRGB, no GPS, and no unexpected border. Check PNG transparency with an imported image that has alpha. Cancel sharing and confirm retry is available.
- Compare the original SHA-256 values before and after export. Inspect the app container’s `RacqeePhotographyLab/Experiments` directory for the matching JSON record and distinct revisions. Try a missing managed source on a disposable installation and check the processing or export error.

## Known limitations and deviations

Visual quality, HDR fallback on representative files, and responsiveness under device memory pressure remain unmeasured. Sharing destinations depend on the system and installed apps. The requested testing deferral departs from the approved automated testing plan. The deployment target remains iOS 17.0.

## Recommended next action

Run the manual checklist on a physical iPhone and send the results and sample exports to the Technical Lead for review.
