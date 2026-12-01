# RAC-CODEX-006 v1.0 · Rapid Creative Photography Exploration

29 November 2026

## Task information

Smart Composition and five effects are implemented for the rapid exploration of LAB-DEV-018 through LAB-DEV-022. Compilation and benchmark integrity are verified. Photographic and functional acceptance on iPhone is pending. Scope follows the creative brief and the relevant sections of RAC-PRD-001, RAC-ART-001, RAC-TECH-001 and RAC-DEV-001.

## Implemented capabilities

**Composition** offers Original, 1:1, 3:4, 4:5 and 9:16. Vision detects full-body regions and uses confident pose landmarks when available. The crop targets a readable player with room for the swing and court context. A candidate preserves the expanded action region and at least 46% of the original pixel area. The workspace shows the retained crop resolution. Ambiguous detections and overly tight ratios leave the original framing visible with an explanation. [Apple body pose detection](https://developer.apple.com/documentation/vision/detecting-human-body-poses-in-images)

**Effects** offers None or one creative effect at a time, with live 0–100% intensity and a direction control for the two motion effects.

| Effect | Processing approach |
| --- | --- |
| Spotlight | A soft ellipse follows the detected player. At full strength the center receives up to +0.18 EV and the surrounding scene −0.65 EV. |
| Film Grain | A seeded grayscale texture is tiled from the source origin at a source-relative scale and blended with Soft Light. The same source and settings use the same seed across previews and exports. |
| Depth Blur | A Vision person-instance mask protects the player over a Gaussian-blurred background. Gentle expansion and feathering preserve nearby detail where possible. This is simulated background blur. |
| Speed Blur | Directional Core Image motion blur softens the background along the chosen angle. The same feathered player protection is used. |
| Motion Trail (Simulated) | Two low-opacity offsets use the visible player silhouette. The original subject is restored over the offsets. Both trails come from the same captured pose. |

The renderer analyzes an upright source sample up to 1536 px off the main thread. One in-memory analysis session reuses player detection and any needed mask for the same source. Candidate masks must overlap the selected player and have a clear best match. Ambiguous or unreliable masks cause a visible skip. [Apple person-instance masking](https://developer.apple.com/documentation/vision/vninstancemaskobservation)

The pipeline runs enhancement, manual adjustments, Signature Look, effect, and then crop. Original comparison still shows the complete source. Preview and native-resolution JPEG/PNG share the same pipeline and crop. Export freezes the resolved crop and effect outcome, asks for confirmation when an effect was skipped, and validates encoded dimensions. Benchmark JSON records the requested ratio, top-left source-pixel crop, effect ID, intensity, direction, recipe version, status, warnings, and grain seed where applicable. Edit schema 5 / engine 1.4 opens earlier configurations with Original composition and None selected.

## Important files

- Added `Models/CreativeConfiguration.swift`, `PhotographyEngine/Analysis/SubjectAnalysis.swift`, `Composition/SmartComposition.swift`, `Effects/CreativeEffects.swift`, and `Effects/CreativeProcessing.swift`.
- Added `Features/LabWorkspace/CreativeControls.swift`. Updated the edit model, shared engine and renderer, Lab Workspace, export preview and export diagnostics.

## Build and verification

Debug build passed for iPhone 17 Pro on the iOS 26.5 simulator using Xcode 26.6. The first build required an explicit CoreGraphics import. The successful build logged only the App Intents metadata extraction warning. Swift 6 and the iOS 17.0 minimum are retained. All six workspace and bundled originals matched their baseline SHA-256 hashes. Existing tests were preserved and automated regression testing was deferred as requested.

## Known limitations and scope

Vision detects people and pose landmarks. Rackets and balls may still fall outside the protected region or person mask. Small players, occlusion, and overlapping people can trigger the fallback. Smart Composition uses one conservative crop policy. Manual subject selection, additional composition styles, dedicated mask controls and the full crop editor were outside this rapid pass. The five effects are experimental, and no on-device visual or performance result is claimed.

For physical-iPhone review, try the requested ratios and effects on all six benchmarks and an import. Compare against Original, check the racket and player edges, and verify a combined look, crop and effect in both export formats. Use a photo without a confidently detected player to check the fallback and export confirmation.
