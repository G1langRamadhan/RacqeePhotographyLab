# RACQEE PHOTOGRAPHY LAB
## Development Task Breakdown
### Version 1.0

---

| Document Information | Detail |
|---|---|
| Document ID | RAC-DEV-001 |
| Version | 1.0 |
| Date | 27 November 2026 |
| Status | Approved |
| Owner | Racqee Product Management |
| Development Method | Incremental Functional Development |
| Platform | Native iOS |
| Development Tools | Xcode & Codex |
| Related PRD | RAC-PRD-001 v1.0 — Approved |
| Related Art Direction | RAC-ART-001 v1.0 — Approved |
| Related Technical Specification | RAC-TECH-001 v1.0 — Approved |
| Total Development Phases | 6 |
| Total Task Groups | 31 |

---

# 01. Development Overview

## 1.1 Development Objective

Develop an independent native iOS application for experimenting with, implementing, and validating Racqee's photography capabilities using original Racqee photographs.

Photography Lab must provide a functional environment for:

- Photo enhancement.
- Color grading.
- Signature Looks.
- Creative photography effects.
- Smart composition.
- Frames and embellishments.
- Activity overlay experiments.
- Photography output validation.

The application is intended for internal experimentation and must remain independent from production Racqee.

## 1.2 Development Principles

- Build only the currently assigned task or phase.
- Maintain a working application throughout development.
- Use original Racqee photographs as the primary benchmark.
- Preserve original image files.
- Separate image processing logic from user interface code.
- Validate actual photography outputs.
- Avoid unnecessary architectural complexity.
- Do not implement unapproved production features.
- Document important technical decisions.
- Prioritize functional results over polished prototype UI.

## 1.3 Priority Definition

| Priority | Definition |
|---|---|
| P0 | Mandatory foundation capability. |
| P1 | Primary creative photography capability. |
| P2 | Experimental capability requiring further validation. |
| Validation | Testing, evaluation, and approval activity. |

P2 features may be deferred if technical feasibility or visual quality is insufficient.

## 1.4 Task Execution Workflow

Every development task follows this workflow:

1. Review requirements.
2. Inspect existing implementation.
3. Identify dependencies.
4. Implement the assigned scope.
5. Build the application.
6. Run relevant automated tests.
7. Perform manual verification.
8. Submit implementation report.
9. Review results.
10. Approve, refine, or defer the task.

A completed implementation is not automatically an approved photography feature.

## 1.5 Task Status

- Backlog.
- Ready for Development.
- In Development.
- Technical Review.
- Visual Review.
- Needs Refinement.
- Completed.
- Deferred.
- Blocked.

Production approval is managed separately from development task status.

---

# PHASE 01 — PROJECT FOUNDATION

Priority: P0

Objective:

Establish a working native iOS application that can load, process, compare, and export real Racqee photographs.

Primary outcome:

**Prove that the photography processing pipeline works.**

---

## LAB-DEV-001 — Project Initialization

### Objective

Initialize an independent Xcode project for Racqee Photography Lab.

### Dependencies

- Approved product documentation.
- Available Xcode installation.

### Implementation Scope

- Create native iOS App project.
- Configure SwiftUI lifecycle.
- Configure initial deployment target.
- Initialize source control.
- Establish minimal project organization.
- Configure application entry point.
- Configure test target.
- Create a basic application interface.

### Initial Configuration

| Setting | Value |
|---|---|
| Product Name | RacqeePhotographyLab |
| Interface | SwiftUI |
| Language | Swift |
| Minimum Deployment | iOS 17.0, subject to compatibility review |
| Storage | Local application storage |
| External Dependencies | None |
| Platform | iPhone |

### Expected Components

- RacqeePhotographyLabApp.
- AppDependencies, if needed.
- Initial root view.
- Test target.
- Project README.

### Acceptance Criteria

- Project builds successfully.
- Application launches successfully.
- No production Racqee dependencies.
- No unnecessary external frameworks.
- Project can be opened and maintained independently.

### Manual Verification

1. Open the project in Xcode.
2. Select an available iPhone simulator.
3. Build and run.
4. Confirm the initial application launches.

### Out of Scope

- Production UI.
- Image filters.
- Vision processing.
- Camera functionality.
- Apple Watch integration.

---

## LAB-DEV-002 — Benchmark Asset Management

### Objective

Prepare the original Racqee photographs as a reusable benchmark dataset.

### Dependencies

LAB-DEV-001.

### Implementation Scope

Add the following six original assets:

| Asset ID | Filename |
|---|---|
| RAC-BEN-001 | Jessey 01.jpg |
| RAC-BEN-002 | Jessey 02.jpg |
| RAC-BEN-003 | Jessey 03.jpg |
| RAC-BEN-004 | Joy 01.jpg |
| RAC-BEN-005 | Joy 02.jpg |
| RAC-BEN-006 | Joy 03.jpg |

Create:

- PhotoAsset metadata model.
- Benchmark asset manifest.
- Resource loading service.
- Source file integrity tracking.

Read and record:

- Pixel dimensions.
- Image format.
- EXIF orientation.
- Embedded color profile where available.
- File size.
- Content checksum.

### Expected Components

- PhotoAsset.
- PhotoSourceType.
- BenchmarkAssetLoader.
- BenchmarkPhotos resource directory.

### Acceptance Criteria

- All six photographs load successfully.
- Original image contents remain unchanged.
- Each photo has a stable asset identifier.
- Image dimensions and orientation are recorded accurately.
- Missing assets produce understandable errors.

### Manual Verification

Verify the filename, preview, orientation, and metadata of each benchmark photograph.

### Important Requirement

Do not resize, recompress, or replace the original benchmark files.

---

## LAB-DEV-003 — Photo Library & Import

### Objective

Allow selection of benchmark photographs and importing additional photographs.

### Dependencies

LAB-DEV-002.

### Implementation Scope

- Display benchmark photo thumbnails.
- Open a selected photograph.
- Add PhotosPicker-based import.
- Copy imported image representation into managed local storage.
- Maintain imported photo metadata.
- Restore imported photographs after application restart.
- Handle invalid and unsupported image files.

### Expected Components

- PhotoLibraryView.
- PhotoLibraryViewModel.
- PhotoImportService.
- LocalPhotoStorage.

### Acceptance Criteria

- All six benchmark photographs are visible.
- A selected photograph opens successfully.
- JPEG, PNG, and supported HEIC files can be imported.
- Imported photographs remain available after restarting the application.
- Import does not request unnecessary full photo library access.

### Manual Verification

Import an additional photograph, open it, close the application, and confirm it remains available after relaunch.

---

## LAB-DEV-004 — Core Photography Processing Pipeline

### Objective

Establish the reusable foundation of the Photography Engine.

### Dependencies

LAB-DEV-002.

### Implementation Scope

- Initialize shared CIContext.
- Decode source images.
- Normalize image orientation exactly once.
- Respect source color profiles.
- Establish SDR processing and sRGB output baseline.
- Create initial EditConfiguration.
- Establish immutable rendering requests.
- Implement identity processing.
- Implement exposure adjustment as the first functional processing stage.
- Support latest-request handling for asynchronous previews.

### Expected Components

- PhotographyEngine.
- ImageNormalizer.
- ImageRenderService.
- EditConfiguration.
- AdjustmentConfiguration.
- RenderRequest.
- RenderResult.

### Acceptance Criteria

- An original image can be decoded correctly.
- Identity configuration produces no intentional visual alteration.
- Exposure adjustment visibly affects the output.
- Exposure can be reset to its neutral value.
- Processing logic is independent from SwiftUI.
- Original file checksum remains unchanged.

### Manual Verification

Use Jessey 01 to render:

- Original.
- Exposure +1 EV.
- Exposure -1 EV.
- Reset exposure.

Confirm that each output behaves as expected.

### Out of Scope

Full adjustments, Signature Looks, creative effects, and Vision processing.

---

## LAB-DEV-005 — Initial Lab Workspace

### Objective

Connect the Photography Engine with a functional internal workspace.

### Dependencies

LAB-DEV-003 and LAB-DEV-004.

### Implementation Scope

- Display selected photograph.
- Display original and processed preview.
- Implement exposure slider.
- Display numeric exposure value.
- Provide reset action.
- Provide original comparison.
- Display source and preview resolution.
- Display rendering status.
- Handle processing failures.

### Expected Components

- LabWorkspaceView.
- LabWorkspaceViewModel.
- PhotoPreviewView.
- AdjustmentSlider.
- ComparisonView.

### Acceptance Criteria

- Selecting a photograph opens the workspace.
- Exposure changes update the processed preview.
- Original and processed images can be compared.
- Reset restores the initial configuration.
- Old render results do not replace newer requested results.
- UI remains responsive.

### Manual Verification

Test all six original photographs and rapidly change exposure values.

Confirm that the final preview matches the final slider value.

---

## LAB-DEV-006 — Initial Image Export

### Objective

Complete the first end-to-end photography workflow.

### Dependencies

LAB-DEV-004 and LAB-DEV-005.

### Implementation Scope

- Render output from the original source.
- Support JPEG export.
- Support PNG export.
- Save processed photographs to Photo Library.
- Support native iOS Share Sheet.
- Preserve output orientation.
- Embed appropriate color profile.
- Strip unnecessary location metadata by default.
- Record basic export diagnostics.

### Expected Components

- PhotoExportService.
- ExportConfiguration.
- ExportResult.
- ExportPreviewView.

### Acceptance Criteria

- Processed photograph can be exported successfully.
- Export uses available source resolution.
- Export reflects the active processing configuration.
- JPEG and PNG output can be opened externally.
- Saving does not modify the original photograph.
- Permission denial and export failure are handled safely.

### Manual Verification

Apply exposure adjustment to Jessey 01 and export it in both JPEG and PNG.

Compare original, preview, and exported results.

---

# PHASE 01 — EXIT GATE

Phase 01 is considered complete when:

- Independent Xcode application builds and runs.
- Six benchmark photographs are available.
- Additional photographs can be imported.
- Original images remain unchanged.
- Exposure adjustment works.
- Original and processed previews can be compared.
- JPEG and PNG exports function.
- Photography Engine is independent from SwiftUI.
- Relevant automated tests pass or limitations are documented.

Required demonstration:

Select Original Photo → Adjust Exposure → Compare → Export.

Do not proceed to Phase 02 until this workflow has been verified.

---

# PHASE 02 — PHOTOGRAPHY FOUNDATION

Priority: P0

Objective:

Develop the fundamental tools required to improve and evaluate photographic quality.

Primary outcome:

**Improve the original photograph before adding creative styling.**

---

## LAB-DEV-007 — Basic Adjustment Engine

### Dependencies

Phase 01 completed.

### Implementation Scope

Implement the complete adjustment configuration:

- Exposure.
- Brightness.
- Contrast.
- Highlights.
- Shadows.
- Saturation.
- Vibrance.
- Temperature.
- Tint.
- Sharpness.
- Vignette.

Use logical parameter ranges defined in RAC-TECH-001.

### Expected Components

- AdjustmentConfiguration.
- AdjustmentProcessor.
- Native filter adapters.
- Parameter validation.
- Adjustment unit tests.

### Acceptance Criteria

- All eleven adjustments produce observable and appropriate results.
- Neutral values produce identity behavior.
- Adjustment order is documented.
- Invalid values are handled safely.
- Adjustments can be combined without cumulative encoding loss.

### Manual Verification

Test each adjustment independently at minimum, neutral, and maximum values using benchmark photographs.

---

## LAB-DEV-008 — Adjustment Workspace & Comparison

### Dependencies

LAB-DEV-007.

### Implementation Scope

- Add adjustment controls.
- Display numeric parameter values.
- Reset individual parameters.
- Reset all adjustments.
- Original-only mode.
- Processed-only mode.
- Side-by-side comparison.
- Press-and-hold original.
- Same-framing comparison.

### Acceptance Criteria

- All implemented parameters can be edited.
- Controls reflect the active configuration.
- Comparison does not modify edit state.
- Reset returns parameters to neutral values.
- Original and processed views use appropriate matching geometry.

### Manual Verification

Adjust several parameters, compare with original, reset one parameter, then reset the complete configuration.

---

## LAB-DEV-009 — Auto Enhancement

### Dependencies

LAB-DEV-007.

### Implementation Scope

- Implement native auto adjustment baseline.
- Disable unwanted automatic crop and rotation.
- Inspect and document applied filters.
- Explore controlled Racqee enhancement using image statistics.
- Provide Auto Enhance toggle.
- Record resolved enhancement parameters.
- Handle enhancement failure.

### Expected Components

- AutoEnhancementService.
- EnhancementConfiguration.
- EnhancementResult.
- ImageStatisticsAnalyzer, if required.

### Acceptance Criteria

- Auto Enhancement can be enabled and disabled.
- Original composition remains unchanged.
- Output does not include unintended creative grading.
- Applied algorithm and parameters are documented.
- Results are evaluated on all six photographs.
- The selected implementation is justified by benchmark results.

### Visual Review

Compare Original versus Auto Enhancement for every benchmark.

Focus on exposure, lighting balance, highlight control, and photographic clarity.

---

## LAB-DEV-010 — Manual Composition

### Dependencies

LAB-DEV-004 and LAB-DEV-008.

### Implementation Scope

- Manual cropping.
- Crop repositioning.
- Digital zoom.
- Rotation.
- Reset composition.
- Output aspect ratio selection.
- Retained resolution calculation.

Supported ratios:

Original, 1:1, 3:4, 4:5, and 9:16.

### Expected Components

- CompositionConfiguration.
- CropGeometry.
- CompositionProcessor.
- CropEditorView.

### Acceptance Criteria

- Every supported ratio produces correct output geometry.
- Rotation does not introduce unintended empty regions.
- Photograph is not stretched.
- Preview and export use consistent crop geometry.
- Available output resolution is displayed.
- Excessive crop can be identified before export.

### Manual Verification

Test all five aspect ratios, different crop positions, rotation, reset, and export.

---

## LAB-DEV-011 — Rendering Optimization & Diagnostics

### Dependencies

LAB-DEV-007 through LAB-DEV-010.

### Implementation Scope

- Interactive preview resolution limit.
- High-quality preview mode.
- Preview request debouncing.
- Cancellation or stale-result rejection.
- Shared rendering context.
- Render duration measurement.
- Output resolution diagnostics.
- Memory profiling baseline.
- Preview-to-export comparison.

### Initial Settings

- Interactive preview: 1280 px maximum long edge.
- High-quality preview: 2048 px maximum long edge.
- Initial debounce: 80 ms.

These values must be evaluated on representative hardware.

### Acceptance Criteria

- Rapid slider movement does not cause outdated previews.
- Full-resolution export does not depend on preview resolution.
- Repeated editing does not create uncontrolled memory growth.
- Render timings are recorded.
- Physical-device performance limitations are documented.

---

# PHASE 02 — EXIT GATE

Phase 02 is complete when:

- All P0 basic adjustments work.
- Auto Enhancement has been evaluated.
- Manual composition works.
- Before & After tools function.
- Reset behavior is reliable.
- Rendering performance has an initial measured baseline.
- Processed images can be exported accurately.

Required demonstration:

Original → Auto Enhance → Manual Adjustment → Crop → Compare → Export.

---

# PHASE 03 — SIGNATURE LOOKS

Priority: P1

Objective:

Develop and validate distinct photographic identities for Racqee.

Primary outcome:

**Establish Racqee's signature photography styles.**

---

## LAB-DEV-012 — Signature Look Infrastructure

### Dependencies

Phase 02 completed.

### Implementation Scope

- LookDefinition model.
- LookConfiguration model.
- Built-in Look registry.
- Versioned Look definitions.
- Look bypass.
- Intensity blending.
- Look-specific processing parameters.
- Experimental Look status.

### Acceptance Criteria

- Look processing is independent from manual adjustments.
- Intensity 0% bypasses the Look contribution.
- Intensity 100% applies the complete Look.
- Manual adjustments remain active when Look intensity is zero.
- Look selection and version are reproducible.

---

## LAB-DEV-013 — Initial Signature Looks

### Dependencies

LAB-DEV-012.

### Implementation Scope

Develop the first four experimental Looks.

| ID | Look | Visual Intent |
|---|---|---|
| LOOK-001 | Classic | Natural and balanced. |
| LOOK-002 | Cinema | Atmospheric and cinematic. |
| LOOK-003 | Vintage | Nostalgic and organic. |
| LOOK-004 | Noir | Expressive monochrome. |

Each Look must have:

- Independent configuration.
- Version number.
- Adjustable intensity.
- Editable processing parameters.
- Documented visual intent.

### Acceptance Criteria

- Four Looks render successfully.
- Each Look has a visually distinguishable identity.
- All six original photographs can use every Look.
- Creative grading preserves the original sporting moment.
- Initial parameter values are marked experimental.

### Visual Review

Evaluate each Look at 25%, 50%, 75%, and 100% intensity.

Reference: RAC-ART-001.

---

## LAB-DEV-014 — Look Inspector & Preset Management

### Dependencies

LAB-DEV-012 and LAB-DEV-013.

### Implementation Scope

- Display Look parameters.
- Modify experimental configuration.
- Save custom preset.
- Rename preset.
- Duplicate preset.
- Reset preset.
- Delete custom preset.
- Import compatible preset configuration.
- Preserve built-in Look definitions.

### Expected Components

- LookInspectorView.
- PresetManagerView.
- PresetStorageService.
- PresetValidator.

### Acceptance Criteria

- Preset parameters can be edited.
- Custom presets persist after application restart.
- Built-in presets remain unchanged.
- Invalid configurations are rejected safely.
- Saved configurations reproduce the expected photographic result.

---

## LAB-DEV-015 — Batch Preview & Benchmark Export

### Dependencies

LAB-DEV-013 and LAB-DEV-014.

### Implementation Scope

- Apply one Look to all benchmark photographs.
- Display original and processed comparison.
- Select Look intensity.
- Record Look version.
- Export individual benchmark results.
- Export matching JSON configurations.
- Record processing warnings.

### Acceptance Criteria

- All six photographs can be evaluated together.
- A single preset configuration is applied consistently.
- Batch processing uses bounded concurrency.
- Individual failed renders are identified.
- Exported results can be traced to their source and configuration.

### Required Benchmark

Evaluate Classic, Cinema, Vintage, and Noir across the complete initial dataset.

---

## LAB-DEV-016 — Extended Signature Looks

### Dependencies

LAB-DEV-015 and initial visual review.

### Implementation Scope

Develop:

- LOOK-005 — Summer.
- LOOK-006 — Impact.

### Acceptance Criteria

- Summer and Impact provide distinct photographic characteristics.
- Both Looks support intensity and preset configuration.
- Summer is tested on available outdoor photographs before final validation.
- Both Looks are evaluated against the complete available benchmark dataset.

### Limitation

Summer cannot receive final visual approval solely from the initial indoor benchmark dataset.

---

## LAB-DEV-017 — LUT Processing Exploration

Priority: Conditional P1.

### Dependencies

LAB-DEV-013 and LAB-DEV-015.

### Implementation Scope

Introduce LUT processing only when adjustment-based grading cannot produce the required photographic character.

Potential capabilities:

- CIColorCube processing.
- Explicit LUT color-space handling.
- Identity LUT validation.
- LUT versioning.
- LUT checksum.
- Look intensity blending.
- Optional compatible .cube import.

### Acceptance Criteria

If implemented:

- Identity LUT passes validation.
- Color transformations behave as expected.
- LUT dimensions and color-space contract are documented.
- Intensity blending works.
- Invalid LUT resources are rejected.

If not required:

Document why adjustment-based processing is sufficient and defer this task.

---

# PHASE 03 — EXIT GATE

Phase 03 is complete when:

- Signature Look infrastructure works.
- Classic, Cinema, Vintage, and Noir are implemented.
- Summer and Impact are implemented or explicitly deferred.
- Intensity controls work.
- Custom presets can be saved.
- Batch Preview works.
- Benchmark images and configurations can be exported.
- LUT feasibility has been evaluated.
- Initial visual review has been completed.

Required demonstration:

Select Photograph → Apply Look → Adjust Intensity → Save Preset → Batch Preview → Export.

---

# PHASE 04 — CREATIVE PHOTOGRAPHY

Priority: P1–P2

Objective:

Develop creative photography capabilities that differentiate Racqee from conventional photo filters.

Primary outcome:

**Create intentional visual interpretations of sporting moments.**

---

## LAB-DEV-018 — Subject Analysis & Smart Composition

Priority: P1.

### Dependencies

Phase 03 completed.

### Implementation Scope

- Vision-based person detection.
- Human body pose analysis where appropriate.
- Subject selection.
- Analysis result caching.
- Balanced Composition.
- Action Composition.
- Editorial Composition.
- Conservative cropping fallback.
- Protected region support for experiments.

### Acceptance Criteria

- Supported photographs receive valid composition candidates.
- Subject selection can be adjusted manually.
- Important action elements are protected conservatively.
- Low-confidence analysis produces a safe fallback.
- Output resolution is displayed.
- Original composition remains available.

### Important Limitation

Person detection must not be presented as validated racket or tennis ball detection.

---

## LAB-DEV-019 — Spotlight Effect

Priority: P1.

### Dependencies

Photography Engine and composition coordinate contract.

### Implementation Scope

- Radial or elliptical lighting mask.
- Manual spotlight positioning.
- Intensity.
- Radius.
- Feather.
- Background exposure adjustment.
- Optional subject-based positioning.

### Acceptance Criteria

- Spotlight produces controlled photographic separation.
- Mask transitions are smooth.
- Effect can be disabled independently.
- Preview and export are consistent.
- No unintended hard circular boundaries.

### Visual Benchmark

Prioritize Joy 01 and Jessey 01, then evaluate all available photographs.

---

## LAB-DEV-020 — Film Grain Effect

Priority: P1.

### Dependencies

Photography Engine.

### Implementation Scope

- Procedural monochrome grain.
- Grain amount.
- Grain size.
- Grain softness.
- Deterministic seed.
- Resolution-aware rendering.

### Acceptance Criteria

- Grain is independently configurable.
- Identical configuration produces reproducible grain within the supported rendering environment.
- Grain remains visually consistent between preview and export.
- Grain does not unnecessarily obscure photographic detail.

### Visual Benchmark

Prioritize Vintage and Noir combinations.

---

## LAB-DEV-021 — Subject Segmentation & Depth Blur

Priority: P2.

### Dependencies

LAB-DEV-018.

### Implementation Scope

- Person segmentation.
- Subject mask preview.
- Mask alignment.
- Feathered mask edges.
- Protected regions.
- Gaussian background blur.
- Segmentation failure fallback.

### Acceptance Criteria

- Subject mask aligns with the original photograph.
- Blur does not produce unintended transparent edges.
- Important sporting elements remain sufficiently visible.
- Mask failures are clearly reported.
- Unreliable effects can be disabled.

### Visual Review

Pay particular attention to racket edges, moving limbs, overlapping objects, and multiple-player scenes.

---

## LAB-DEV-022 — Speed Blur & Simulated Motion Trail

Priority: P2.

### Dependencies

LAB-DEV-021 or a validated manually protected subject mask.

### Implementation Scope

Explore two independent creative effects.

Speed Blur:

- Directional background blur.
- Direction control.
- Intensity.
- Subject protection.

Simulated Motion Trail:

- Directional artistic trails.
- Trail length.
- Controlled opacity.
- Subject-region compositing.
- Primary image preservation.

### Acceptance Criteria

- Effects produce reviewable photographic outputs.
- The original sporting moment remains recognizable.
- Simulated motion is identified accurately.
- No generated body poses are presented as real movements.
- Effects can be independently enabled and disabled.

### Visual Benchmark

Prioritize Jessey 01 and Joy 03.

### Exit Decision

Validate, refine, or defer each effect individually.

---

## LAB-DEV-023 — Captured Motion & Motion Echo Feasibility

Priority: P2 — Research Only.

### Dependencies

Access to relevant information about Racqee's capture architecture.

### Investigation Scope

- Determine whether sequential frames are retained.
- Determine available frame resolution.
- Determine timestamp accuracy.
- Investigate temporal frame alignment.
- Assess actual motion compositing feasibility.
- Identify future capture-system requirements.

### Acceptance Criteria

Produce a feasibility report identifying:

- Available data.
- Missing data.
- Technical limitations.
- Required future changes.
- Recommended implementation approach.

### Out of Scope

- Modifying production camera architecture.
- Implementing a new capture buffer.
- Generating fictional sequential poses.
- Claiming genuine motion reconstruction without sequential data.

---

# PHASE 04 — EXIT GATE

Phase 04 is complete when:

- Smart Composition has been implemented and evaluated, or its remaining limitations are documented.
- Spotlight and Film Grain are functional.
- P2 effects have implementation results or documented deferral decisions.
- Segmentation limitations are documented.
- Motion effects have accurate classifications.
- Creative effects can be combined with Signature Looks.

Required demonstration:

Apply Look → Select Composition → Apply Creative Effect → Compare → Export.

---

# PHASE 05 — FRAMES & OVERLAYS

Priority: P1–P2

Objective:

Develop photographic presentation and personal storytelling capabilities.

Primary outcome:

**Transform processed photographs into share-ready visual content.**

---

## LAB-DEV-024 — Presentation Canvas Engine

Priority: P1.

### Dependencies

Phase 04 completed or explicitly deferred experiments.

### Implementation Scope

- Resolution-independent canvas configuration.
- Photo placement.
- Canvas background.
- Border rendering.
- Photo content bounds.
- Preserve-photo-pixels output mode.
- Fixed-output-canvas mode.
- Accurate export dimensions.

### Acceptance Criteria

- Canvas output matches declared dimensions.
- Photograph is not stretched.
- Border and canvas do not unexpectedly crop content.
- Preview and exported presentation are consistent.
- No automatic photographic upscaling.

---

## LAB-DEV-025 — Frame Library

Priority: P1–P2.

### Dependencies

LAB-DEV-024.

### Required P1 Frames

- FRAME-001 — Gallery.
- FRAME-002 — Film Border.

### Optional P2 Experiments

- FRAME-003 — Date Stamp.
- FRAME-004 — Editorial.
- FRAME-005 — Court Diary.
- FRAME-006 — Contact Sheet.

### Implementation Scope

- Border color.
- Border thickness.
- Typography.
- Branding visibility.
- Date visibility.
- Photo placement.

### Acceptance Criteria

- Gallery and Film Border render successfully.
- Frame properties are configurable.
- Typography is readable.
- Frame configuration is serializable.
- Export contains the intended frame appearance.
- Contact Sheet, if implemented, uses genuine available photographs.

---

## LAB-DEV-026 — Activity Overlay Experiments

Priority: P2.

### Dependencies

LAB-DEV-024.

### Implementation Scope

- ActivityOverlayData model.
- Sample session information.
- Editorial Stats.
- Glass Stats.
- Minimal Stats.
- Field visibility.
- Overlay position.
- Typography rendering.

### Acceptance Criteria

- Overlay data is independent from layout.
- Sample data is clearly identified.
- Overlay visibility is configurable.
- Preview and export contain consistent presentation.
- Unavailable information is not fabricated.
- No health data is collected.

### Out of Scope

Apple Watch, HealthKit, actual workout tracking, and advanced analytics.

---

## LAB-DEV-027 — Creative Style Combination Experiments

Priority: P2 — Validation.

### Dependencies

Relevant Look, Effect, Composition, and Frame modules.

### Implementation Scope

Explore complete creative configurations based on RAC-ART-001.

Proposed combinations:

- The Classic.
- The Motion.
- The Athlete.
- The Editorial.
- The Memory.
- The Weekend.

### Acceptance Criteria

- Supported combinations can be reproduced.
- Individual components remain independently configurable.
- Unavailable effects are identified.
- Export reflects the complete configuration.
- Every combination remains experimental until visual review.

### Important Requirement

Do not implement a polished production Creative Styles interface at this stage.

The purpose is validating photographic combinations.

---

# PHASE 05 — EXIT GATE

Phase 05 is complete when:

- Presentation Canvas Engine functions.
- Gallery and Film Border function.
- Optional frames and overlays have clear experiment status.
- Presentation export is accurate.
- Supported creative combinations can be evaluated.
- Photography remains the primary visual element.

Required demonstration:

Original Photograph → Look → Effect → Composition → Frame → Final Export.

---

# PHASE 06 — VALIDATION & HANDOFF

Priority: Validation.

Objective:

Determine which Photography Lab capabilities are suitable for future Racqee production integration.

Primary outcome:

**Approved, reproducible, and technically understood photography capabilities.**

---

## LAB-DEV-028 — Comprehensive Technical QA

### Dependencies

All implemented phases.

### Implementation Scope

- Unit testing.
- Integration testing.
- Image processing regression testing.
- Original file integrity tests.
- Preview and export consistency.
- Color-space validation.
- Orientation validation.
- Preset persistence.
- Physical-device profiling.
- Memory usage assessment.
- Failure-state verification.

### Acceptance Criteria

- No unresolved critical technical issues.
- Original files remain unchanged.
- Supported configurations restore correctly.
- Export dimensions and orientation are correct.
- Physical-device performance is documented.
- Test failures and limitations are reported.

Performance measurements must be distinguished from the proposed targets in RAC-TECH-001.

---

## LAB-DEV-029 — Visual Benchmark & Art Direction Review

### Dependencies

Implemented photography capabilities.

### Implementation Scope

- Expand representative benchmark dataset.
- Export original and processed comparisons.
- Evaluate Signature Looks.
- Evaluate creative effects.
- Evaluate composition.
- Evaluate frames.
- Evaluate complete creative combinations.
- Record parameter configurations.
- Score results using the approved Art Direction criteria.

### Acceptance Criteria

- Each implemented Look has documented benchmark results.
- Each evaluated effect has a clear status.
- Critical authenticity issues are rejected.
- Visual limitations are documented.
- Selected configurations are reproducible.

### Visual Decision

- Visually Validated.
- Needs Refinement.
- Deferred.
- Rejected.

---

## LAB-DEV-030 — User Preference Validation & Feature Approval

### Dependencies

LAB-DEV-029.

### Implementation Scope

- Prepare original versus processed comparisons.
- Define exploratory user testing protocol.
- Establish evaluation thresholds before testing.
- Collect photography preferences.
- Evaluate share-readiness.
- Identify preferred Looks and creative combinations.
- Evaluate whether external editing is still required.
- Produce production feature shortlist.

### Acceptance Criteria

- User feedback is documented.
- Sample limitations are acknowledged.
- Product decisions are linked to visual and technical evidence.
- Approved features are distinguished from experimental features.
- Deferred features have documented reasons.

---

## LAB-DEV-031 — Designer & Production Handoff

### Dependencies

LAB-DEV-028, LAB-DEV-029, and LAB-DEV-030.

### Implementation Scope

Prepare:

- Approved photography output library.
- Approved Look configurations.
- Approved Effect configurations.
- Approved Frame configurations.
- Before & After examples.
- Supported parameter ranges.
- Known limitations.
- Performance measurements.
- Reusability assessment.
- Production UX recommendations.
- Designer handoff brief.

### Acceptance Criteria

- Designer receives actual processed Racqee photographs.
- Developer can reproduce approved configurations.
- Technical limitations are communicated.
- Production feature scope is clearly defined.
- Experimental features are not presented as production-ready.

### Out of Scope

Production Racqee implementation.

Production development requires a separate approved PRD and architecture review.

---

# 02. Dependency Overview

| Phase | Dependency | Required Output |
|---|---|---|
| Phase 01 | Approved planning documents | Working photo processing workflow |
| Phase 02 | Phase 01 approval | Photography foundation |
| Phase 03 | Phase 02 approval | Signature Looks and benchmark tools |
| Phase 04 | Phase 03 approval | Creative photography capabilities |
| Phase 05 | Phase 04 review | Frames and storytelling experiments |
| Phase 06 | Implemented capabilities | Validation and handoff |

Within each phase, tasks may be grouped where their implementation is closely related.

Independent tasks may be developed in parallel when appropriate, provided the working application remains stable.

---

# 03. Standard Codex Task Instruction

Every Codex implementation prompt must specify:

- Assigned task IDs.
- Current development phase.
- Relevant approved documents.
- Objective.
- Implementation scope.
- Technical requirements.
- Existing dependencies.
- Acceptance criteria.
- Required tests.
- Out-of-scope requirements.
- Reporting requirements.

Codex must not treat the full PRD as an instruction to implement all features at once.

Before implementation, Codex must inspect the existing project.

After implementation, Codex must build and run relevant tests where supported.

Any unresolved technical decision must be recorded rather than silently assumed.

---

# 04. Implementation Report Template

Each development task or task group must conclude with the following report.

## Task Information

- Task ID:
- Task Name:
- Phase:
- Implementation Status:

## Implemented Capabilities

Describe completed functionality.

## Files Changed

List created, modified, and removed files.

## Technical Decisions

Describe important implementation decisions and rationale.

## Build Results

- Build status.
- Build target.
- Errors or warnings.

## Test Results

- Automated tests executed.
- Passed tests.
- Failed tests.
- Tests not executed and reasons.

## Manual Verification

Provide exact instructions for testing the implemented feature in Xcode or on an iPhone.

## Acceptance Criteria

Report each criterion as passed, failed, or not verified.

## Known Limitations

Describe remaining defects, incomplete functionality, and technical constraints.

## Specification Deviations

Describe any differences from approved requirements.

## Recommended Next Action

Identify the next development task or required refinement.

---

# 05. Approval Gate

Before a phase advances, Product Management must review:

- Implementation report.
- Build and test status.
- Manual verification results.
- Relevant screenshots or exported photographs.
- Remaining defects.
- Architecture deviations.
- Visual quality, where applicable.

Possible decisions:

- Approved — proceed to next phase.
- Approved with documented limitations.
- Needs Refinement — remain in current phase.
- Blocked — resolve dependency.
- Deferred — remove experiment from current implementation scope.

P0 functionality cannot be silently deferred.

---

# 06. Source Control Strategy

Recommended approach:

- Use an independent local Git repository.
- Keep production Racqee in a separate repository or isolated project.
- Maintain a stable main branch.
- Use task-specific branches when helpful.
- Create meaningful commits after verified functionality.
- Avoid committing temporary exports and rendering caches.
- Never commit signing secrets or credentials.
- Keep experimental configurations versioned.

Example commit messages:

- feat: initialize photography lab
- feat: add original benchmark photo library
- feat: implement core image rendering pipeline
- feat: add exposure adjustment and comparison
- feat: support jpeg and png export
- test: verify source image integrity

Commit strategy may be simplified for solo prototyping.

---

# 07. Development Risk Management

| Risk | Mitigation |
|---|---|
| Implementing too many features simultaneously | Restrict Codex to assigned tasks. |
| Prototype UI takes excessive time | Use standard SwiftUI components. |
| Filters appear attractive only on one photograph | Evaluate every Look across the benchmark dataset. |
| Original image quality is reduced | Use immutable source files and non-destructive processing. |
| Preview and export differ | Use shared logical processing pipeline. |
| Performance is inadequate | Profile actual devices and optimize measured bottlenecks. |
| Segmentation excludes sporting equipment | Use conservative protection and fallback behavior. |
| Genuine sequential frames are unavailable | Defer captured-motion implementation. |
| Creative effects do not improve photography | Refine or reject them based on evidence. |
| Prototype components cannot be reused | Maintain clear engine boundaries and review production architecture. |

---

# 08. Overall Definition of Done

Racqee Photography Lab v1.0 is considered complete when:

- All mandatory P0 tasks are completed.
- P1 capabilities are implemented or explicitly deferred.
- P2 experiments have documented outcomes.
- The application remains independently functional.
- Original source files are preserved.
- Photography Engine remains modular.
- Configurations are reproducible.
- Technical validation is completed.
- Visual benchmark results are available.
- User preference testing is documented.
- Approved feature shortlist is available.
- Designer handoff material is prepared.
- Production integration requirements are identified.
- No critical unresolved blocker remains.

Completing the Lab does not automatically approve all features for production Racqee.

---

# 09. Initial Development Assignment

Phase 01 — Project Foundation.

Tasks:

- LAB-DEV-001 — Project Initialization.
- LAB-DEV-002 — Benchmark Asset Management.
- LAB-DEV-003 — Photo Library & Import.
- LAB-DEV-004 — Core Photography Processing Pipeline.
- LAB-DEV-005 — Initial Lab Workspace.
- LAB-DEV-006 — Initial Image Export.

Implementation should begin with project initialization and benchmark asset preparation, followed by the first functional image processing workflow.

---

# 10. Specification Alignment Note

The Art Direction and initial Technical Specification used different identifiers for Motion Echo.

Approved resolution:

- EFFECT-005 — Motion Trail.
  - Simulated mode.
  - Captured mode, feasibility only.
- EFFECT-006 — Motion Echo.

The canonical identifiers follow RAC-ART-001 and RAC-PRD-001.

This is a documentation correction and does not introduce additional implementation scope.

Record the correction in a technical decision before implementing the relevant effects. The Markdown export of RAC-TECH-001 aligns sections 15.7 and 15.8 accordingly.

---

# 11. Revision History

| Version | Date | Description |
|---|---|---|
| 1.0 | 27 November 2026 | Initial development breakdown covering six phases, 31 task groups, implementation requirements, acceptance criteria, dependencies, validation gates, and Codex reporting standards. |
| 1.0 | 27 November 2026 | Product Owner approval; approval status and specification alignment note updated for Markdown export. No scope change. |

---

**End of Document**

Racqee Product Management

Your game. Your style. Your story.
