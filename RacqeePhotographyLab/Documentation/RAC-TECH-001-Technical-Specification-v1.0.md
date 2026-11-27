# RACQEE PHOTOGRAPHY LAB
## Technical Specification
### Version 1.0

---

| Document Information | Detail |
|---|---|
| Document ID | RAC-TECH-001 |
| Version | 1.0 |
| Date | 27 November 2026 |
| Status | Approved for Prototype Development |
| Owner | Racqee Product Management |
| Project | Racqee Photography Lab |
| Related PRD | RAC-PRD-001 v1.0 |
| Related Art Direction | RAC-ART-001 v1.0 |
| Platform | Native iOS |
| Application Type | Independent Functional Prototype |
| Primary Technology | SwiftUI, Core Image, Vision |

---

# 01. Technical Overview

## 1.1 Purpose

Racqee Photography Lab merupakan independent native iOS application yang digunakan untuk mengembangkan dan memvalidasi photography capabilities sebelum diintegrasikan ke production Racqee.

Technical objectives:

- Develop reusable image processing components.
- Validate Signature Looks using original Racqee photographs.
- Support non-destructive image editing.
- Enable controlled photography experiments.
- Support reproducible processing configurations.
- Validate creative photography effects.
- Measure image processing performance.
- Prepare approved components for future production integration.

## 1.2 Technical Philosophy

Build a functional prototype with production-oriented components.

Photography Lab interface bersifat internal dan tidak memerlukan production-level visual polish.

Photography Engine harus dikembangkan dengan mempertimbangkan maintainability, testability, modularity, dan future integration.

## 1.3 Proposed Platform Configuration

| Configuration | Initial Proposal |
|---|---|
| Product Name | Racqee Photography Lab |
| Xcode Project Type | iOS App |
| Interface | SwiftUI |
| Language | Swift |
| Deployment Target | iOS 17.0 or later |
| Architecture | Modular MVVM with processing services |
| Processing | On-device |
| Persistence | Local files and JSON |
| Device Focus | iPhone |
| Network Dependency | None |
| Third-party Dependencies | None initially |

iOS 17 merupakan proposed minimum deployment target. Final compatibility harus diperiksa terhadap target perangkat dan minimum iOS version production Racqee.

Swift language mode harus mengikuti stable toolchain yang tersedia dan mendukung concurrency checking.

---

# 02. System Architecture

## 2.1 Architectural Layers

Photography Lab dibagi menjadi lima architectural layers.

### Presentation Layer

Responsibilities:

- SwiftUI screens.
- User interactions.
- Parameter controls.
- Original and processed previews.
- Loading and error states.

Presentation Layer tidak boleh mengimplementasikan image processing secara langsung.

### Application Layer

Responsibilities:

- Edit session management.
- User action coordination.
- Preview render scheduling.
- Preset selection.
- Experiment management.
- Export coordination.

### Photography Engine

Responsibilities:

- Image normalization.
- Basic enhancement.
- Manual adjustments.
- Color grading.
- Creative effects.
- Composition.
- Image rendering.

Photography Engine harus independen dari SwiftUI.

### Analysis Layer

Responsibilities:

- Subject detection.
- Human body pose analysis.
- Person segmentation.
- Smart crop analysis.
- Analysis result caching.

### Infrastructure Layer

Responsibilities:

- Photo import.
- File management.
- Preset storage.
- Configuration serialization.
- Image export.
- Diagnostics.

## 2.2 Dependency Direction

Presentation

↓ Application

↓ Photography Engine / Analysis / Creative Studio

↓ Native Apple Frameworks

Storage, import, dan export services diakses melalui interfaces yang jelas.

Photography Engine tidak boleh memiliki dependency terhadap:

- SwiftUI views.
- Navigation state.
- Production Racqee codebase.
- User account services.
- Network services.
- Subscription systems.

## 2.3 Architecture Guidelines

- Prefer straightforward service-based architecture.
- Introduce protocols where testing or replacement provides value.
- Avoid unnecessary dependency injection frameworks.
- Avoid excessive architectural abstractions.
- Separate mutable UI state from immutable rendering requests.
- Use value-type configurations where appropriate.
- Do not implement future modules before they are needed.

---

# 03. Project Structure

Proposed Xcode project organization:

```text
RacqeePhotographyLab/
├── App/
│   ├── RacqeePhotographyLabApp.swift
│   └── AppDependencies.swift
├── Features/
│   ├── PhotoLibrary/
│   ├── LabWorkspace/
│   ├── Comparison/
│   ├── PresetManager/
│   ├── BatchPreview/
│   └── ExportPreview/
├── Models/
│   ├── PhotoAsset.swift
│   ├── EditConfiguration.swift
│   ├── AdjustmentConfiguration.swift
│   ├── LookConfiguration.swift
│   ├── EffectConfiguration.swift
│   ├── CompositionConfiguration.swift
│   ├── FrameConfiguration.swift
│   ├── OverlayConfiguration.swift
│   └── ExportConfiguration.swift
├── PhotographyEngine/
│   ├── Core/
│   ├── Normalization/
│   ├── Enhancement/
│   ├── Adjustments/
│   ├── ColorGrading/
│   ├── Looks/
│   ├── Effects/
│   ├── Composition/
│   ├── Rendering/
│   └── Analysis/
├── CreativeStudio/
│   ├── Frames/
│   ├── Overlays/
│   └── Templates/
├── Services/
│   ├── PhotoImport/
│   ├── PhotoExport/
│   ├── PresetStorage/
│   ├── FileStorage/
│   └── Diagnostics/
├── Resources/
│   ├── BenchmarkPhotos/
│   ├── BuiltInPresets/
│   └── LUTs/
├── Documentation/
│   ├── TechnicalDecisions/
│   ├── Experiments/
│   └── KnownLimitations/
└── Tests/
```

Struktur tersebut merupakan logical target architecture, bukan requirement untuk membuat seluruh folder dan file sejak Phase 01.

Developer hanya perlu membuat komponen yang digunakan pada phase aktif.

## 3.1 Future Module Extraction

Photography Engine pada tahap awal dapat dikembangkan dalam application target.

Setelah module boundaries dan kebutuhan production lebih jelas, engine dapat diekstraksi menjadi local Swift Package.

Proposed future module: RacqeePhotographyKit.

Module extraction bukan Phase 01 requirement.

---

# 04. Photo Asset Management

## 4.1 Initial Benchmark Resources

| Asset ID | Filename |
|---|---|
| RAC-BEN-001 | Jessey 01.jpg |
| RAC-BEN-002 | Jessey 02.jpg |
| RAC-BEN-003 | Jessey 03.jpg |
| RAC-BEN-004 | Joy 01.jpg |
| RAC-BEN-005 | Joy 02.jpg |
| RAC-BEN-006 | Joy 03.jpg |

Original photographs harus disimpan sebagai image file resources tanpa unnecessary resizing atau recompression.

Developer harus memastikan penggunaan foto telah memperoleh izin yang diperlukan.

## 4.2 Asset Storage Strategy

Bundled benchmark images:

- Read-only application resources.
- Retain original file contents.
- Accessible using stable asset identifiers.
- Available offline.

Imported images:

- Stored inside application sandbox.
- Assigned unique identifiers.
- Copied into managed local storage.
- Original imported representation preserved.
- Remain available after application restart.

Import dari Photos Library tidak boleh dianggap selalu memberikan camera-original RAW file. Aplikasi harus mencatat representasi file yang benar-benar diterima.

## 4.3 Proposed PhotoAsset Model

```swift
struct PhotoAsset: Identifiable, Codable {
    let id: String
    let filename: String
    let sourceType: PhotoSourceType
    let relativeFilePath: String
    let pixelWidth: Int
    let pixelHeight: Int
    let orientation: Int
    let contentHash: String
    let importedAt: Date?
}
```

PhotoAsset merupakan metadata model dan tidak menyimpan full-resolution UIImage atau CIImage.

## 4.4 Supported Input

Initial supported formats:

- JPEG.
- PNG.
- HEIC, when decoding is supported.

RAW, ProRAW, Live Photo video components, HDR-specific editing, dan animated images tidak termasuk initial processing scope.

## 4.5 Image Normalization

Responsibilities:

- Validate readable image data.
- Read pixel dimensions.
- Read EXIF orientation.
- Respect embedded color profile.
- Normalize orientation exactly once.
- Normalize image coordinate origin.
- Create preview representation.
- Preserve source file.

Core Image dan Image I/O digunakan untuk mempersiapkan processing source.

Original preview berarti tampilan tanpa creative processing, dengan orientation dan color management yang benar.

---

# 05. Image Processing Pipeline

## 5.1 Logical Pipeline

Original File

↓ Decode and Orientation Normalization

↓ Image Analysis, when required

↓ Auto Enhancement

↓ Manual Adjustments

↓ Signature Look

↓ Creative Effects

↓ Crop and Rotation

↓ Frames

↓ Activity Overlays

↓ Output Color Conversion

↓ Preview or Export

## 5.2 Processing Contract

Setiap processing component menerima image input dan configuration, kemudian menghasilkan image output atau structured processing result.

Conceptual interface:

```swift
protocol ImageProcessingStage {
    associatedtype Configuration

    func process(
        image: CIImage,
        configuration: Configuration,
        context: ProcessingContext
    ) throws -> CIImage
}
```

Interface tersebut bersifat conceptual dan dapat disesuaikan dengan kebutuhan concrete Swift implementation.

Tidak semua processing components harus menggunakan protocol yang sama. Geometry, analysis, dan layout rendering dapat memiliki interfaces tersendiri.

## 5.3 Processing Rules

- Always start from the immutable source image.
- Apply active stages in a deterministic order.
- Skip disabled stages.
- Avoid repeated JPEG encoding.
- Avoid unnecessary UIImage conversions.
- Maintain finite image extent.
- Preserve valid alpha behavior.
- Report failed or skipped stages.
- Never silently substitute fabricated processing results.

## 5.4 Coordinate System

Gunakan normalized image coordinates antara 0 dan 1 sebagai configuration representation.

Canonical configuration convention:

- Origin: top-left.
- X increases toward the right.
- Y increases toward the bottom.

Photography Engine bertanggung jawab mengonversi canonical coordinates ke Core Image dan Vision coordinate systems.

Requirements:

- Normalize source orientation before analysis.
- Use the same oriented source geometry for masks and crop calculations.
- Transform all dependent coordinates when rotation is applied.
- Validate crop rectangles against image bounds.
- Prevent unintended stretching.

## 5.5 Processing Extent

Blur, gradients, dan compositing dapat menghasilkan extent yang berbeda dari input.

Setiap stage harus memastikan output geometry valid.

Untuk blur:

- Extend or clamp image edges when necessary.
- Apply the blur.
- Crop back to the expected image extent.

Final rendering tidak boleh menghasilkan transparent edges atau unexpected black borders.

---

# 06. Rendering Engine

## 6.1 Core Image Context

Gunakan shared, long-lived CIContext.

Responsibilities:

- Reuse rendering resources.
- Manage color space.
- Render CIImage into output representations.
- Support hardware acceleration where available.
- Avoid creating a new CIContext for every adjustment.

Mutable CIFilter instances tidak boleh digunakan secara bersamaan oleh rendering tasks yang berbeda.

## 6.2 Rendering Modes

### Interactive Preview

Purpose: Provide responsive visual feedback while editing.

Initial resolution:

- Maximum long edge: 1280 pixels.

### High-quality Preview

Purpose: Inspect final photography quality after editing.

Initial resolution:

- Maximum long edge: 2048 pixels.

### Export

Purpose: Render final image from the original source using the selected configuration.

Resolution:

- Available native resolution after crop.
- Explicit canvas dimensions for framed layouts.
- No automatic photographic upscaling.

Preview limits tidak boleh memperbesar foto yang resolusinya lebih kecil dari target.

Nilai resolution limits merupakan starting configuration yang dapat diubah berdasarkan profiling.

## 6.3 Preview Scheduling

- UI submits immutable render requests.
- Render requests receive unique identifiers.
- New requests supersede outdated preview requests.
- Apply a short debounce during rapid slider movement.
- Execute expensive processing outside the main UI execution path.
- Publish only the latest valid result.
- Support cooperative cancellation.
- Discard stale results when underlying operations cannot be interrupted.

Initial debounce proposal: 80 milliseconds.

Final preview harus dirender setelah slider interaction selesai.

## 6.4 Export Rendering

Export menggunakan immutable snapshot dari configuration pada saat export dimulai.

Perubahan slider setelah export dimulai tidak boleh mengubah hasil export yang sedang berlangsung.

Full-resolution export tasks harus dijalankan dengan concurrency yang dibatasi untuk menjaga memory usage.

## 6.5 Preview and Export Consistency

Preview dan export harus menggunakan:

- Identical logical processing stages.
- Identical preset versions.
- Identical normalized crop geometry.
- Identical effect parameters.
- Identical color management rules.

Spatial effects harus menyesuaikan radius dan ukuran terhadap resolution yang dirender.

Preview dan export tidak harus pixel-identical karena perbedaan sampling dan resolusi, tetapi karakter visual dan komposisinya harus konsisten.

---

# 07. Color Management

## 7.1 Initial Color Strategy

Photography Lab v1.0 menggunakan SDR image processing.

Proposed working and output configuration:

- Working color space: extended linear sRGB.
- Standard output color space: sRGB.
- Output color profile embedded when applicable.
- HDR-specific output deferred.
- Display P3 output considered after baseline validation.

Input color profiles harus dihormati dan dikonversi secara benar.

## 7.2 Color Processing Rules

- Do not repeatedly convert color spaces between stages.
- Do not reinterpret Display P3 pixels as sRGB.
- Do not discard embedded profiles unnecessarily.
- Avoid hard clipping between creative processing stages.
- Convert to the final output color space at rendering.
- Document tone mapping behavior for unsupported HDR inputs.

## 7.3 LUT Color Space

Setiap LUT harus memiliki declared color space.

LUT yang dibuat untuk gamma-encoded sRGB tidak boleh diperlakukan sebagai linear RGB LUT tanpa conversion yang sesuai.

Requirements:

- Validate LUT dimensions.
- Validate cube data format.
- Record LUT color space.
- Record LUT version and checksum.
- Include identity LUT tests.
- Reject unsupported LUT formats.

---

# 08. Basic Photo Adjustments

## 8.1 Adjustment Configuration

```swift
struct AdjustmentConfiguration: Codable, Equatable {
    var exposureEV: Double = 0
    var brightness: Double = 0
    var contrast: Double = 1
    var highlights: Double = 0
    var shadows: Double = 0
    var saturation: Double = 1
    var vibrance: Double = 0
    var temperatureShift: Double = 0
    var tintShift: Double = 0
    var sharpness: Double = 0
    var vignette: Double = 0
}
```

Configuration values represent logical Lab controls.

Adapter functions bertanggung jawab menerjemahkan logical values ke actual Core Image parameters.

## 8.2 Proposed Adjustment Ranges

| Adjustment | Minimum | Default | Maximum |
|---|---:|---:|---:|
| Exposure | -2 EV | 0 EV | +2 EV |
| Brightness | -0.25 | 0 | +0.25 |
| Contrast | 0.5 | 1.0 | 1.5 |
| Highlights | -1 | 0 | +1 |
| Shadows | -1 | 0 | +1 |
| Saturation | 0 | 1.0 | 2.0 |
| Vibrance | -1 | 0 | +1 |
| Temperature Shift | -1500 K | 0 | +1500 K |
| Tint Shift | -50 | 0 | +50 |
| Sharpness | 0 | 0 | 1 |
| Vignette | 0 | 0 | 1 |

These are proposed logical UI ranges, not declarations of the supported native API range.

Highlights and shadows use neutral-centered logical controls. Their mapping must respect the semantics of the selected Core Image filter.

Temperature Shift represents relative white-balance adjustment, not a measured absolute scene color temperature.

## 8.3 Core Image Implementation Candidates

| Adjustment | Native Implementation |
|---|---|
| Exposure | CIExposureAdjust |
| Brightness | CIColorControls |
| Contrast | CIColorControls |
| Saturation | CIColorControls |
| Highlights | CIHighlightShadowAdjust or controlled tone curve |
| Shadows | CIHighlightShadowAdjust or controlled tone curve |
| Vibrance | CIVibrance |
| Temperature | CITemperatureAndTint |
| Tint | CITemperatureAndTint |
| Sharpness | CISharpenLuminance |
| Vignette | CIVignette |

## 8.4 Adjustment Order

Proposed internal order:

1. Exposure.
2. White balance.
3. Highlight and shadow correction.
4. Brightness and contrast.
5. Saturation and vibrance.
6. Sharpness.
7. Vignette.

Order must be documented and versioned.

Changes to processing order require benchmark regression testing.

## 8.5 Identity Requirement

Default adjustment configuration must produce no intentional visual change.

Native filters with non-neutral default values must be configured explicitly or skipped.

All parameter values must be checked for:

- Valid numeric values.
- Finite values.
- Supported ranges.
- Correct units.

---

# 09. Auto Enhancement

## 9.1 Objective

Improve the baseline photograph before applying creative color grading.

## 9.2 Initial Implementation Strategy

Explore two approaches.

### Approach A — Native Auto Adjustment

Use CIImage.autoAdjustmentFilters as an experimental baseline.

Requirements:

- Enable enhancement only.
- Disable automatic crop and leveling.
- Inspect the returned filters.
- Exclude unsupported or unwanted corrective effects.
- Record applied filter parameters.
- Compare against original photographs.

Native automatic enhancement output may vary across OS versions and source images.

### Approach B — Racqee Controlled Enhancement

Use deterministic image statistics and controlled adjustment values.

Potential analysis:

- Luminance distribution.
- Highlight clipping.
- Shadow distribution.
- Color balance.
- Contrast distribution.

Generate a versioned AdjustmentConfiguration from analysis results.

No generative content modification is permitted.

## 9.3 Recommended Production-oriented Approach

Approach A serves as a baseline for comparison.

Approach B should be preferred if it provides more consistent, controllable, and reproducible Racqee photography results.

Final selection depends on actual Photography Lab testing.

## 9.4 Reproducibility

Auto Enhancement configuration must record:

- Enhancement enabled state.
- Enhancement algorithm identifier.
- Algorithm version.
- Resolved adjustment parameters where available.
- Relevant analysis results.

If native automatic parameters cannot be fully reproduced across environments, the limitation must be documented.

## 9.5 Fallback

If automatic enhancement fails:

- Preserve the original image.
- Continue with supported manual processing.
- Report the failure in diagnostics.
- Do not apply arbitrary strong correction.

---

# 10. Signature Looks Engine

## 10.1 Architecture

Each Signature Look is a versioned photography configuration.

Initial implementations should use combinations of:

- Color adjustments.
- Tone curves.
- Channel mixing.
- Color matrices.
- Color balance.
- Three-dimensional LUTs when necessary.

Do not implement six completely independent image processing engines.

## 10.2 Look Identifiers

| ID | Look |
|---|---|
| LOOK-000 | Original / Look Bypass |
| LOOK-001 | Classic |
| LOOK-002 | Cinema |
| LOOK-003 | Vintage |
| LOOK-004 | Noir |
| LOOK-005 | Summer |
| LOOK-006 | Impact |

LOOK-000 disables the Look stage only.

A separate Show Original action bypasses all editing stages.

## 10.3 Proposed LookDefinition Model

```swift
struct LookDefinition: Identifiable, Codable {
    let id: String
    let name: String
    let version: Int
    let schemaVersion: Int
    let parameters: LookParameters
    let lutReference: LUTReference?
    let isBuiltIn: Bool
}
```

Selected Look state:

```swift
struct LookConfiguration: Codable {
    var lookID: String = "LOOK-000"
    var lookVersion: Int = 1
    var intensity: Double = 1
}
```

Intensity uses normalized values from 0 to 1 internally.

UI displays 0–100%.

## 10.4 Look Intensity Processing

Given:

- A = image before the Look stage.
- B = image after applying the full Look.
- t = normalized Look intensity.

Conceptual result:

    result = A × (1 - t) + B × t

The blend must operate using consistent color and alpha conventions.

Requirements:

- Intensity 0 returns the pre-Look image.
- Intensity 1 returns the full Look output.
- Manual adjustments remain active at intensity 0.
- Creative effects remain independent.
- Intermediate intensity values produce smooth transitions.

Do not simply reduce the saturation of the final image to simulate intensity.

## 10.5 Look Implementation Strategy

### LOOK-001 — Classic

Initial approach:

- Mild tonal correction.
- Controlled contrast.
- Natural saturation.
- Neutral color balance.
- Subtle detail enhancement.

Candidate components:

- CIColorControls.
- CIToneCurve.
- Controlled color balance.

Classic is independent from Auto Enhancement.

Avoid unnecessary double correction when both are active.

### LOOK-002 — Cinema

Initial approach:

- Controlled S-shaped tone curve.
- Cool shadows.
- Subtle warm highlights.
- Selective saturation control.

Candidate components:

- CIToneCurve.
- CIColorMatrix.
- Custom channel operations.
- CIColorCubeWithColorSpace when needed.

### LOOK-003 — Vintage

Initial approach:

- Controlled black-point lift.
- Soft highlight compression.
- Warm tonal character.
- Muted green and overall saturation.

Film Grain remains a separate effect.

### LOOK-004 — Noir

Initial approach:

- Weighted monochrome conversion.
- Controlled luminance mapping.
- Expressive contrast.
- Highlight and shadow separation.

Avoid relying solely on a saturation value of zero.

### LOOK-005 — Summer

Initial approach:

- Open shadows.
- Gentle warmth.
- Soft tonal contrast.
- Controlled pastel color treatment.

Outdoor benchmark photographs are required before final validation.

### LOOK-006 — Impact

Initial approach:

- Stronger tonal separation.
- Controlled saturation.
- Crisp detail.
- Defined shadows.

Avoid aggressive sharpening and highlight clipping.

## 10.6 Preset Parameter Development

Do not treat illustrative tone curves or palettes from RAC-ART-001 as finalized filter parameters.

Initial Look configurations must be:

- Explicitly versioned.
- Clearly marked Experimental.
- Editable inside Photography Lab.
- Evaluated on all available benchmark photos.

Final parameter values will be approved after visual experiments.

---

# 11. LUT Processing

## 11.1 Purpose

Three-dimensional LUTs provide more expressive color transformation when basic adjustment combinations are insufficient.

## 11.2 Initial Strategy

Start with adjustable Core Image processing.

Introduce LUT support only when:

- A Look requires more selective color transformations.
- Adjustment-based grading cannot achieve the approved visual direction.
- LUT behavior can be reproduced and tested.

## 11.3 LUT Specification

| Property | Initial Proposal |
|---|---|
| Cube Size | 32 × 32 × 32 |
| Internal Representation | RGBA Float32 data |
| Color Space | Explicitly declared |
| Versioning | Required |
| Checksum | Required |
| Intensity | Handled by Look blending |
| Source | Original Racqee configurations or licensed assets |

Use CIColorCube or CIColorCubeWithColorSpace according to the LUT color-space contract.

Support for importing external .cube files is optional and should not block initial Signature Look development.

If .cube import is implemented, domain ranges, channel ordering, file dimensions, and unsupported variants must be validated.

## 11.4 LUT Validation

- Identity LUT produces no intentional color change.
- Known RGB test samples render correctly.
- Cube data ordering is correct.
- Alpha behavior is valid.
- Color-space conversions are correct.
- Invalid LUT files are rejected safely.

---

# 12. Preset Management

## 12.1 Built-in Presets

Stored as application resources.

Requirements:

- Read-only definitions.
- Stable identifiers.
- Explicit preset versions.
- Schema version.
- Editable copies rather than direct modification.

## 12.2 Custom Presets

Stored as JSON within application support storage.

Supported operations:

- Create from existing Look.
- Save custom configuration.
- Rename.
- Duplicate.
- Load.
- Reset.
- Delete.
- Export.
- Import compatible configuration.

## 12.3 Preset Versioning

Editing a built-in Look creates a draft configuration.

Saving an updated custom preset creates an identifiable revision.

Historical experiment results must remain associated with the version that generated them.

## 12.4 Configuration Validation

Imported configuration must reject:

- Unknown required schema versions.
- Invalid numeric values.
- Missing required identifiers.
- Unsupported parameter types.
- Invalid effect combinations.
- Missing required LUT resources.

Do not silently replace an unavailable preset version with the newest version.

---

# 13. Composition Engine

## 13.1 Composition Configuration

```swift
struct CompositionConfiguration: Codable {
    var aspectRatio: PhotoAspectRatio
    var cropRect: NormalizedRect
    var rotationDegrees: Double
    var mode: CompositionMode
}
```

Supported modes:

- Original.
- Manual.
- Balanced.
- Action.
- Editorial.

## 13.2 Supported Aspect Ratios

- Original.
- 1:1.
- 3:4.
- 4:5.
- 9:16.

All ratios represent width-to-height.

## 13.3 Manual Crop

Requirements:

- Crop repositioning.
- Zoom.
- Rotation.
- Aspect ratio selection.
- Reset.
- Valid crop bounds.
- No stretching.
- No unsupported transparent areas.

Proposed rotation control: -15 degrees to +15 degrees.

This is an experimental creative rotation range and may be adjusted after testing.

Crop geometry must be calculated in the defined rotated image coordinate space and transformed consistently into source coordinates.

## 13.4 Smart Composition

Smart Composition is initially a rule-based system supported by Vision analysis.

Candidate inputs:

- Person bounding regions.
- Body pose keypoints.
- Subject selection.
- Subject mask bounds.
- Optional manually protected regions.
- Original image dimensions.
- Desired aspect ratio.

The initial system must not claim reliable racket or tennis ball detection unless such capability has been separately implemented and validated.

## 13.5 Composition Candidate Generation

Generate valid crop candidates that satisfy the requested aspect ratio.

Evaluate candidates based on:

- Subject visibility.
- Protected region coverage.
- Subject placement.
- Negative space.
- Retained source pixels.
- Crop aggressiveness.

Suggested styles:

Balanced: Preserve the player and meaningful court environment.

Action: Use closer framing while retaining important action elements.

Editorial: Use intentional negative space and expressive placement.

Scoring weights remain experimental.

## 13.6 Subject Selection

When multiple people are detected:

- Do not automatically assume the largest person is the intended player.
- Allow manual subject selection in the Lab.
- Retain the original composition when selection is ambiguous.
- Reuse the selected subject during the edit session.

## 13.7 Fallback Conditions

Use conservative crop or manual composition when:

- No person is detected.
- Pose confidence is insufficient.
- Important action elements may be cropped.
- Selected ratio requires excessive cropping.
- Source resolution becomes inadequate.

Display the resulting crop resolution before export.

---

# 14. Subject Analysis and Segmentation

## 14.1 Vision Analysis Service

Responsibilities:

- Detect human body poses.
- Generate person masks where supported.
- Return analysis confidence and geometry.
- Support manual subject selection.
- Cache reusable results.

Candidate native APIs:

- VNDetectHumanBodyPoseRequest.
- VNDetectHumanRectanglesRequest.
- VNGeneratePersonSegmentationRequest.
- VNGeneratePersonInstanceMaskRequest where available.

The final API choice depends on deployment target and benchmark performance.

## 14.2 Analysis Result Model

```swift
struct SubjectAnalysisResult {
    let subjects: [DetectedSubject]
    let analysisVersion: String
    let sourceAssetID: String
    let processingDuration: TimeInterval
    let warnings: [AnalysisWarning]
}
```

Segmentation masks should be managed separately from persistent Codable metadata.

## 14.3 Analysis Caching

Cache key must include:

- Source image identity.
- Source orientation.
- Analysis input dimensions.
- Analysis algorithm or request revision.
- Selected analysis quality.

Changing color grading intensity must not trigger unnecessary person segmentation.

## 14.4 Mask Processing

Mask pipeline:

1. Generate person mask.
2. Map the mask to oriented image coordinates.
3. Select the intended subject when possible.
4. Refine mask edges conservatively.
5. Apply optional feathering.
6. Validate subject coverage.
7. Use the mask for compositing.

Mask data must be interpreted as mask values rather than creative RGB image content.

## 14.5 Known Limitations

Generic person segmentation may not include:

- Tennis rackets.
- Tennis balls.
- Small accessories.
- Motion-blurred extremities.
- Objects overlapping the player.

A person mask is not equivalent to an accurate tennis action mask.

Protected regions may be added manually during experiments.

Effects that depend on unreliable masks must be reduced, disabled, or marked as failed.

---

# 15. Creative Effects Engine

## 15.1 Effect Architecture

Effects are independent processing modules.

Each effect has:

- Unique effect ID.
- Version.
- Enabled state.
- Intensity.
- Effect-specific parameters.
- Optional analysis dependency.
- Availability status.

Multiple effects can be combined in a documented order.

Effect ordering is part of the reproducible configuration.

## 15.2 EFFECT-001 — Spotlight

Priority: P1

Initial implementation:

- Radial or elliptical mask.
- Manual center position.
- Adjustable radius.
- Feathered transition.
- Selective background exposure reduction.
- Optional automatic center from subject analysis.

Candidate implementation:

- CIRadialGradient.
- CIExposureAdjust.
- CIBlendWithMask.
- Affine transforms for elliptical masks.

Proposed logical controls:

| Parameter | Range |
|---|---|
| Intensity | 0–1 |
| Center | Normalized point |
| Radius | 0.10–1.00 of image reference dimension |
| Feather | 0–1 |
| Background Exposure | -2 to 0 EV |

Initial mode does not require person segmentation.

## 15.3 EFFECT-002 — Film Grain

Priority: P1

Initial implementation:

- Procedural monochrome noise texture.
- Controlled spatial frequency.
- Controlled opacity.
- Luminance-aware blending.
- Deterministic seed.

Requirements:

- Grain remains consistent between preview and export.
- Grain size scales appropriately with output dimensions.
- Re-rendering must not randomly change grain appearance.
- Noise coordinates must remain anchored consistently to the source or declared output coordinate system.

Use a seedable procedural noise implementation or deterministic texture generation.

A random generator without reproducible seed control is insufficient for final preset reproducibility.

Proposed controls:

- Amount.
- Size.
- Softness.
- Seed.

## 15.4 EFFECT-003 — Depth Blur

Priority: P2

Implementation:

1. Generate subject mask.
2. Create blurred image using Gaussian blur.
3. Composite original foreground over blurred background.
4. Refine edge transitions.
5. Preserve source extent.

Candidate APIs:

- Vision person segmentation.
- CIGaussianBlur.
- CIBlendWithMask.

Initial logical blur radius: 0–2% of the selected image reference dimension.

The final effect radius must scale consistently between preview and export.

Fallback: Disable the effect when subject separation is unreliable.

## 15.5 EFFECT-004 — Speed Blur

Priority: P2

Implementation:

- Generate directional background blur.
- Protect selected player region.
- Composite with feathered subject mask.
- Allow manual direction and intensity.

Candidate API: CIMotionBlur.

Proposed controls:

- Intensity.
- Direction.
- Blur radius.
- Subject protection.
- Edge feathering.

Classified as simulated creative photography.

Actual camera panning is not implied.

## 15.6 EFFECT-005 — Simulated Motion Trail

Priority: P2

Purpose: Create artistic movement impressions from a single photograph.

Initial exploration:

- Subject region masking.
- Directional image displacement.
- Directional blur.
- Controlled compositing.
- Reduced opacity in secondary trails.
- Primary source image retained.

Proposed controls:

- Direction.
- Trail length.
- Intensity.
- Opacity decay.
- Subject protection.

Movement direction may be configured manually.

Single-image processing must not claim to reconstruct the player's actual previous body positions.

## 15.7 EFFECT-005 — Captured Motion Trail (captured mode)

Status: Feasibility only.

Requires sequential original frames from the same captured movement.

Potential future pipeline:

- Frame timestamp validation.
- Frame alignment.
- Subject mask extraction.
- Temporal compositing.
- Controlled exposure blending.

Not included in initial implementation.

## 15.8 EFFECT-006 — Motion Echo

Status: Feasibility only.

Requires genuine sequential poses and frame data.

The original six benchmark photographs must not be assumed to form valid consecutive swing sequences.

Production capture architecture must be reviewed before implementation.

No fabricated or generated player poses are permitted.

---

# 16. Frames and Presentation Engine

## 16.1 Rendering Approach

Use resolution-independent layout definitions rendered using Core Graphics and appropriate text rendering APIs.

The final export must be produced at explicit pixel dimensions.

SwiftUI preview screenshots must not be used as the primary image export mechanism.

## 16.2 Canvas Model

```swift
struct CanvasConfiguration: Codable {
    var width: Int
    var height: Int
    var backgroundColor: CodableColor
    var photoPlacement: NormalizedRect
}
```

Canvas dimensions represent final output pixels.

Frame layout and photo crop are separate concepts.

## 16.3 Output Modes

Mode A — Preserve Photo Pixels

Add border area around the photo.

Final canvas may be larger than the cropped photograph.

Mode B — Fixed Output Canvas

Preserve selected final canvas aspect ratio.

Fit the photo inside the allocated content area without unintended stretching or automatic upscaling.

Both modes must report the actual photo and final canvas dimensions.

## 16.4 Initial Frame Implementation

FRAME-001 — Gallery:

- Border color.
- Border thickness.
- Photo placement.
- Optional branding.

FRAME-002 — Film Border:

- Dark or neutral canvas.
- Controlled frame markings.
- Optional typography.

P2 presentation experiments:

- Date Stamp.
- Editorial.
- Court Diary.
- Contact Sheet.

## 16.5 Typography

- Use explicit font settings.
- Scale typography relative to final canvas dimensions.
- Support safe margins.
- Maintain readability.
- Use system fonts initially.
- Do not introduce unlicensed font assets.

---

# 17. Activity Overlay Engine

## 17.1 Data Model

Activity information must remain independent from layout rendering.

```swift
struct ActivityOverlayData: Codable {
    var sessionDurationSeconds: Int?
    var detectedForehands: Int?
    var detectedBackhands: Int?
    var capturedMoments: Int?
    var sessionDate: Date?
    var courtName: String?
    var dataSource: ActivityDataSource
}
```

Prototype dataSource must identify sample data.

## 17.2 Data Rules

- No Apple Watch integration.
- No HealthKit access.
- No health data collection.
- Use sample session data for visual experiments.
- Clearly label simulated values in experimental exports.
- Hide unavailable values instead of inventing measurements.

## 17.3 Overlay Layouts

OVERLAY-001 — Editorial Stats.

OVERLAY-002 — Glass Stats.

OVERLAY-003 — Minimal Stats.

Configuration:

- Enabled fields.
- Layout identifier.
- Position.
- Typography.
- Foreground color.
- Background treatment.
- Branding visibility.

## 17.4 Glass Overlay Rendering

Glass appearance requires a translucent surface and, when applicable, a blurred sample of the underlying image region.

Do not rely exclusively on SwiftUI Material for the exported image.

The rendered export must contain the intended visual appearance.

---

# 18. Edit Configuration

## 18.1 Master Configuration

```swift
struct EditConfiguration: Codable {
    var schemaVersion: Int
    var engineVersion: String
    var sourceAssetID: String
    var enhancement: EnhancementConfiguration
    var adjustments: AdjustmentConfiguration
    var look: LookConfiguration
    var effects: [EffectConfiguration]
    var composition: CompositionConfiguration
    var frame: FrameConfiguration?
    var overlay: OverlayConfiguration?
    var export: ExportConfiguration
}
```

This model is conceptual and will be refined during implementation.

## 18.2 Configuration Principles

- Source images are immutable.
- Configuration stores editing instructions.
- All required numeric parameters have documented units.
- Default configurations produce identity behavior.
- Processing order is versioned.
- Unsupported features are explicitly identified.
- Configuration can be serialized and restored.

## 18.3 Experiment Snapshot

Every exported benchmark should record:

- Source asset ID and checksum.
- Engine version.
- Look ID and version.
- Resolved enhancement parameters.
- Active effects and their versions.
- Composition configuration.
- Frame and overlay configuration.
- Export settings.
- Relevant OS and device information.
- Experiment revision.

This provides traceability and helps reproduce results.

Exact pixel-for-pixel equality across different OS versions or GPU implementations is not guaranteed.

---

# 19. Local Persistence

## 19.1 Storage Categories

Application Support:

- Imported original images.
- Custom presets.
- Saved edit configurations.
- Experiment metadata.

Caches:

- Image thumbnails.
- Preview results.
- Reusable analysis masks.
- Temporary rendering intermediates.

Temporary Directory:

- Share Sheet export files.
- Temporary encoded images.

## 19.2 Persistence Requirements

- Use stable identifiers.
- Use atomic writes for JSON configurations.
- Validate files when loading.
- Handle corrupted files safely.
- Use schema versioning.
- Keep disposable caches separate from persistent assets.
- Clear temporary data when no longer required.
- Do not store photos in UserDefaults.

No database is required for the initial prototype.

SwiftData may be considered later if experiment or asset management becomes significantly more complex.

---

# 20. Prototype Application Interface

## 20.1 Photo Library

Responsibilities:

- Display benchmark photo thumbnails.
- Import photographs through PhotosPicker.
- Open selected photograph.
- Display image information.
- Handle missing resources and import errors.

## 20.2 Lab Workspace

Responsibilities:

- Display selected source photograph.
- Display processed preview.
- Provide available processing controls.
- Apply and reset configuration.
- Show rendering status.
- Provide export action.

Suggested ViewModel: LabWorkspaceViewModel.

The ViewModel owns UI-facing edit state but delegates rendering to Photography Engine.

## 20.3 Comparison

Required modes:

- Original.
- Processed.
- Side-by-side.
- Press-and-hold original.
- Same-framing comparison.

When testing color grading, original and processed images must use equivalent geometry.

## 20.4 Preset Manager

Responsibilities:

- Display built-in and custom presets.
- Edit draft configurations.
- Save revisions.
- Import and export configuration files.

## 20.5 Batch Preview

Responsibilities:

- Apply selected Look to multiple benchmark images.
- Render thumbnails using bounded concurrency.
- Display original and processed results.
- Record processing failures.
- Export individual results.

Batch Preview should initially process one image at a time or use a small controlled task limit.

## 20.6 Diagnostics

Internal diagnostics:

- Source resolution.
- Preview resolution.
- Crop resolution.
- Output canvas resolution.
- Current render duration.
- Look and effect versions.
- Active processing stages.
- Segmentation mask preview.
- Warnings and fallback states.

Diagnostics must not block normal experimentation.

---

# 21. Export System

## 21.1 Supported Formats

| Format | Initial Support |
|---|---|
| JPEG | Required |
| PNG | Required |
| HEIC | Optional |
| RAW | Out of scope |

## 21.2 Export Settings

Proposed configuration:

```swift
struct ExportConfiguration: Codable {
    var format: ExportFormat
    var jpegQuality: Double
    var resolutionMode: ExportResolutionMode
    var includeLocationMetadata: Bool
}
```

Initial JPEG quality: 0.95.

This value is an encoding setting, not a guarantee that 95% of source image quality is retained.

## 21.3 Export Pipeline

1. Freeze active configuration.
2. Load original image.
3. Normalize orientation.
4. Render active processing stages.
5. Apply composition.
6. Render frames and overlays.
7. Convert to output color space.
8. Encode final image.
9. Validate output dimensions.
10. Save or share.
11. Record export metadata.

Use Image I/O or appropriate native image encoding APIs.

## 21.4 Metadata Policy

Default export policy:

- Correct image orientation.
- Embed appropriate color profile.
- Remove unnecessary location metadata.
- Do not copy private EXIF fields indiscriminately.
- Preserve relevant capture information only when intentionally supported.

Location metadata export is disabled by default.

## 21.5 Save and Share

Supported destinations:

- Native iOS Share Sheet.
- Save to Photos Library.
- Files through supported sharing mechanisms.

Request add-only Photo Library permission when saving is the only direct library access required.

Photo import should use system PhotosPicker without requesting unnecessary full library access.

## 21.6 Benchmark Naming

Example:

RAC-BEN-001_LOOK-002_v01_I75_NONE_4x5_R01.jpg

Matching experiment configuration:

RAC-BEN-001_LOOK-002_v01_I75_NONE_4x5_R01.json

The experiment revision and configuration must distinguish otherwise identical filenames generated with different parameters.

---

# 22. Performance Requirements

## 22.1 Proposed Performance Targets

Initial engineering targets on a representative physical iPhone:

| Operation | Initial Target |
|---|---|
| Benchmark library loading | Within 1 second |
| Cached photo selection and preview | Within 300 ms |
| Basic adjustment preview render | P95 ≤ 150 ms |
| Signature Look preview render | P95 ≤ 200 ms |
| Cached-mask effect preview | P95 ≤ 300 ms |
| First subject segmentation | P95 ≤ 1.5 seconds |
| Six-photo batch thumbnail preview | Within 3 seconds |
| Basic full-resolution export, up to 12 MP | P95 ≤ 3 seconds |

These targets are engineering hypotheses.

They are not measured Racqee Photography Lab performance results.

Final targets must be established after physical-device profiling.

## 22.2 Measurement Conditions

Record:

- Device model.
- iOS version.
- Build configuration.
- Image dimensions.
- Preview dimensions.
- Active processing stages.
- Cold or warm rendering state.
- Cache availability.
- Render duration.
- End-to-end UI latency.

Measure cold-start and warm-cache behavior separately.

P95 targets require a sufficient number of repeated measurements.

Use at least 30 repeated renders for initial per-operation profiling, where practical.

## 22.3 Optimization Strategy

- Reuse CIContext.
- Downsample interactive previews.
- Cache analysis results.
- Skip identity stages.
- Avoid repeated image decoding.
- Avoid excessive CPU-GPU conversions.
- Bound rendering concurrency.
- Cancel or discard outdated previews.
- Profile before introducing custom Metal code.

## 22.4 Memory Management

Requirements:

- Avoid keeping unnecessary full-resolution processed copies.
- Release temporary rendering resources.
- Limit concurrent exports.
- Clear disposable caches under memory pressure.
- Test repeated editing sessions.
- Monitor memory using Instruments.

No final memory budget is defined before the target device and original capture resolution are verified.

---

# 23. Error Handling

## 23.1 Error Categories

- Missing benchmark resource.
- Unsupported image format.
- Image decoding failure.
- Invalid adjustment configuration.
- Missing preset version.
- Invalid LUT.
- Subject detection failure.
- Segmentation failure.
- Rendering failure.
- Export failure.
- Photo Library permission denied.
- Insufficient storage.

## 23.2 Error Behavior

- Keep the original asset available.
- Preserve valid edit configuration.
- Display understandable error states.
- Allow retry when appropriate.
- Record technical details for internal diagnostics.
- Avoid application crashes.
- Do not silently claim a failed effect was applied.

If an active effect cannot be rendered, the Lab must report the effect as skipped or failed.

Exporting with a skipped effect must be explicitly acknowledged.

---

# 24. Testing Strategy

## 24.1 Unit Tests

Required coverage:

- Adjustment parameter validation.
- Default configuration identity.
- Look intensity boundaries.
- Crop geometry.
- Coordinate conversion.
- Rotation bounds.
- Preset serialization.
- Preset schema validation.
- Version resolution.
- LUT validation.
- Canvas dimensions.
- Activity sample-data rules.

## 24.2 Image Processing Tests

Use synthetic test fixtures:

- Solid color images.
- RGB color charts.
- Grayscale gradients.
- Checkerboards.
- Transparent images.
- Different EXIF orientations.
- Different supported color profiles.

Test objectives:

- No unintended color shifts in identity mode.
- Correct output dimensions.
- Correct orientation.
- Valid image extent.
- Correct crop behavior.
- Smooth intensity transitions.
- Correct mask alignment.
- Reproducible grain within the supported rendering environment.

## 24.3 Regression Tests

Maintain a small set of reference outputs for approved engine configurations.

Use appropriate numeric tolerances or perceptual image comparison rather than requiring exact JPEG byte equality across hardware and OS environments.

Visual reference updates require documented review.

## 24.4 Original File Integrity Tests

Compare source file checksums before and after editing, reset, and export.

Acceptance: Original source contents remain unchanged.

## 24.5 Integration Tests

- Import → Process → Export.
- Select benchmark → Apply Look → Reset.
- Save preset → Restart app → Restore preset.
- Apply crop → Export.
- Apply multiple effects → Export.
- Export while preview configuration changes.
- Rapid slider movement.
- Rendering cancellation.
- Missing asset handling.
- Invalid preset import.
- Photo permission denial.

## 24.6 Physical Device Tests

Simulator is suitable for:

- Interface development.
- Basic workflow testing.
- Configuration tests.
- Selected rendering tests.

Physical iPhone testing is required for:

- Image processing performance.
- Vision processing.
- Memory usage.
- Color consistency.
- Export performance.
- Photo Library behavior.
- Real device interaction responsiveness.

---

# 25. Photography Benchmark Testing

Every Signature Look must be evaluated on all six initial benchmark photographs.

Initial experiment matrix:

- Original.
- Auto Enhancement only.
- Look only at 25%.
- Look only at 50%.
- Look only at 75%.
- Look only at 100%.

After independent Look validation:

- Auto Enhancement + Look.
- Composition + Look.
- Look + Creative Effect.
- Complete Creative Style.

Primary evaluation references: RAC-ART-001 v1.0.

## 25.1 Benchmark Output Requirements

Every experiment should provide:

- Original photograph.
- Processed photograph.
- Configuration snapshot.
- Look and effect versions.
- Output dimensions.
- Processing duration.
- Known limitations.
- Visual evaluation result.

Do not declare a Look visually validated solely because its implementation compiles and renders successfully.

---

# 26. Implementation Phases

## Phase 01 — Project Foundation

Implement:

- Independent Xcode project.
- Benchmark photo resources.
- PhotoAsset model.
- Photo Library.
- Photo import.
- Source image normalization.
- Shared CIContext.
- Basic processing pipeline.
- One working adjustment as proof of processing.
- Original and processed preview.
- Basic JPEG and PNG export.

Exit gate: A real original Racqee photo can be loaded, processed, compared, and exported without changing the original file.

## Phase 02 — Photography Foundation

Implement:

- Full basic adjustment controls.
- Auto Enhancement experiments.
- Comparison tools.
- Manual composition.
- Aspect ratio selection.
- Reset.
- Preview scheduling.
- Rendering diagnostics.

Exit gate: All P0 photography capabilities function correctly and provide controllable output.

## Phase 03 — Signature Looks

Implement:

- LookDefinition model.
- Classic.
- Cinema.
- Vintage.
- Noir.
- Intensity blending.
- Custom preset management.
- Batch Preview.
- Configuration export.

Then:

- Summer.
- Impact.
- LUT support if required.

Exit gate: Signature Looks are editable, reproducible, and ready for visual evaluation on all benchmark photographs.

## Phase 04 — Creative Photography

Implement:

- Smart Composition.
- Subject analysis.
- Spotlight.
- Deterministic Film Grain.

Then evaluate:

- Depth Blur.
- Speed Blur.
- Simulated Motion Trail.
- Captured Motion Trail feasibility.
- Motion Echo feasibility.

Exit gate: Creative effects produce reviewable outputs or have documented feasibility limitations.

## Phase 05 — Frames and Overlays

Implement:

- Canvas rendering.
- Gallery Frame.
- Film Border.
- Frame configuration.
- Editorial experiments.
- Sample Activity Overlays.
- Final presentation export.

Exit gate: Photography can be combined with supported presentation components and exported accurately.

## Phase 06 — Validation and Handoff

Complete:

- Automated testing.
- Physical-device profiling.
- Visual benchmark evaluation.
- User preference testing.
- Technical documentation.
- Approved preset shortlist.
- Known limitations.
- Reusability assessment.
- Designer handoff materials.

Exit gate: Product Management can determine which components are suitable for production integration.

---

# 27. Codex Development Rules

Codex must:

- Read approved PRD, Art Direction, and Technical Specification.
- Work on the explicitly assigned development phase.
- Inspect existing code before making changes.
- Use native Apple frameworks.
- Preserve original photography assets.
- Keep processing logic separate from SwiftUI.
- Avoid unnecessary third-party dependencies.
- Avoid placeholder functionality presented as completed.
- Build and test after meaningful changes.
- Report unavailable tests and build limitations.
- Document technical decisions.
- Report deviations from specification.
- Avoid modifying production Racqee.
- Avoid implementing future phases without explicit approval.

Each development phase must conclude with an implementation report.

Required report:

1. Implemented capabilities.
2. Files and modules changed.
3. Architecture decisions.
4. Build results.
5. Test results.
6. Known limitations.
7. Manual verification instructions.
8. Pending requirements.
9. Recommended next action.

---

# 28. Future Production Integration

Photography Lab does not modify the released Racqee application.

Before production integration:

- Review existing production architecture.
- Confirm source image format and capture resolution.
- Confirm supported iOS versions.
- Review existing Vision and AI detection pipeline.
- Identify reusable analysis data.
- Validate memory and thermal implications.
- Extract or adapt approved engine modules.
- Integrate only approved presets and effects.
- Implement designer-approved production experience.
- Perform production-specific QA.

Potential reusable components:

- Image processing engine.
- Adjustment configuration.
- Signature Look definitions.
- LUT assets.
- Crop calculation.
- Creative effect modules.
- Frame rendering.
- Overlay rendering.
- Export configuration.

Actual reusability must be confirmed against the existing Racqee codebase.

---

# 29. Technical Risks and Mitigation

| Risk | Mitigation |
|---|---|
| Excessive digital cropping | Report retained resolution and use conservative crop. |
| Weak source image detail | Avoid claiming restoration of unavailable detail. |
| Inconsistent color grading | Expand benchmark dataset and maintain versioned presets. |
| Preview and export mismatch | Shared processing pipeline and normalized parameters. |
| Incorrect image orientation | Normalize once and test all relevant EXIF orientations. |
| Color-space mismatch | Explicit working and output color spaces. |
| Segmentation excludes racket | Conservative masking and manual protected regions. |
| Multiple-player ambiguity | Manual subject selection. |
| Random grain inconsistency | Deterministic noise generation. |
| High memory usage | Downsample preview and bound concurrency. |
| Slider rendering latency | Debounce and latest-request scheduling. |
| Production incompatibility | Review architecture before integration. |
| Missing sequential frames | Defer captured motion effects. |
| Overengineering | Implement only the active development phase. |
| Unauthorized use of reference assets | Use original or appropriately licensed resources. |

---

# 30. Technical Definition of Done

Photography Lab technical development is considered complete when:

- All mandatory P0 capabilities function correctly.
- P1 components are implemented or explicitly deferred.
- P2 experiments have documented status.
- Source files remain unchanged.
- Image processing is independent from UI.
- Configurations are serializable and reproducible within documented constraints.
- Preview and export are visually consistent.
- Errors and unsupported states are handled.
- Automated tests pass or limitations are documented.
- Physical-device performance is measured.
- Validated benchmark outputs are available.
- Technical decisions are documented.
- Approved components have a clear production integration path.

Completion of technical implementation does not constitute production feature approval.

---

# 31. Open Technical Questions

| Question | Resolution Stage |
|---|---|
| What is the production minimum iOS version? | Foundation planning |
| Which iPhone is the representative target device? | Foundation planning |
| What are the original capture dimensions and formats? | Asset inspection |
| Does production Racqee retain camera frames around detected movements? | Motion feasibility |
| What analysis data can be reused from Racqee AI detection? | Production architecture review |
| Which Look requires a custom LUT? | Signature Look experiments |
| What are the final approved filter parameters? | Visual validation |
| What is an acceptable minimum crop resolution? | Composition experiments |
| Is a Swift Package appropriate for production integration? | Architecture review |
| What performance targets are achievable? | Physical-device profiling |

---

# 32. Revision History

| Version | Date | Description |
|---|---|---|
| 1.0 | 27 November 2026 | Initial technical architecture, image processing pipeline, rendering strategy, configuration models, module specifications, testing, performance targets, and implementation phases. |
| 1.0 | 27 November 2026 | Product Owner approval for prototype development; Markdown export. Sections 15.7 and 15.8 effect IDs aligned with the approved RAC-DEV-001 specification alignment note: EFFECT-005 Motion Trail (simulated/captured modes), EFFECT-006 Motion Echo. No implementation scope change. |

---

**End of Document**

Racqee Product Management

Your game. Your style. Your story.
