# RAC-CODEX-006 v1.1 · Creative Photography Refinement

30 November 2026

## Status

The refinement covers Smart Composition and the five existing experimental effects in LAB-DEV-018 through LAB-DEV-022. The app compiles. Physical-iPhone photographic acceptance remains pending.

## Effects and findings

| Effect | Finding and change |
| --- | --- |
| Spotlight | The previous broad mask combined +0.18 EV and −0.65 EV at full strength. The revised, tighter feathered mask uses a midtone lift equivalent to about +0.45 EV and background exposure down to −1.24 EV. The subject curve rolls into a fixed white point. |
| Film Grain | The previous tile averaged two random bytes, then used Soft Light at up to 29% opacity. Its particles were about 2.1 source pixels on a benchmark, below one pixel at the 480 px inspection size. The replacement applies signed monochrome luminance noise with reduced strength near black and white. Source-anchored particles are about 7.5 source pixels on a benchmark. The seed is stable, and 0% bypasses the effect. |
| Depth Blur | Previously skipped whenever the person-instance gate failed. The renderer now tries a validated instance mask, then a validated semantic mask for a single clear player, then an approximate soft action region. Gaussian radius scales to 2% of the source short edge at full strength. The app identifies the protection method. |
| Speed Blur | Previously shared the instance-mask gate. Uses the same fallbacks as Depth Blur, directional blur up to 7.3% of the source short edge, and clamped image boundaries. |
| Motion Trail (Simulated) | Still needs a usable silhouette. Two feathered offsets trail behind the chosen direction, with stronger near-trail opacity and the original subject restored over both. With no usable mask, the workspace shows the rejection and the simulated effect is skipped. |

## Subject analysis

The old validation inferred a mask box from raw bitmap row indices and compared it with bottom-left Vision coordinates. New validation measures foreground coverage in explicit Core Image regions, checks density and spill, and rejects ambiguous matches. A workspace disclosure shows the chosen player, mask thumbnail, coverage and specific Vision or validation errors. Semantic segmentation analyzes a padded player crop and maps the result back to the upright source. [Apple person segmentation](https://developer.apple.com/documentation/vision/applying-matte-effects-to-people-in-images-and-video)

A local macOS diagnostic on all six originals reproduced the vertical row mismatch. The old comparison would give 0–12% overlap with the player box against its required 25%. All six instance masks cleared the new check, with foreground coverage of 1.41–2.77%. All five effects changed rendered pixels at 50% on the 480 px samples. Film Grain changed the red channel by a mean of 3.20–3.37 levels on an 8-bit scale. These measurements establish that the render path produces changes on macOS. Their photographic quality and the iPhone fallback paths still need device review.

## Smart Composition v2

**Original / No Crop** restores the complete frame. Wide, Balanced and Close-up operate with the source aspect ratio or 1:1, 3:4, 4:5 and 9:16. Wide favors the largest frame with a 42% area floor. Balanced targets roughly 48% player height or three quarters of the available frame height, with a 30% area floor. Close-up aims for 72% player height, with a 17% floor for seven or more confident landmarks and 22% otherwise. Expanded pose and swing bounds take priority. Crop size stays at or above a 720 px short edge where the source permits. The app warns below 35% retained area or a 1080 px short edge and shows actual export dimensions. Position sliders keep the action region inside the frame. In the macOS diagnostic, Close-up at the source ratio retained 17–22% of the pixels across the six originals, from 1247 × 1663 to 1416 × 1888.

Experiment JSON records framing, aspect ratio, crop position, applied crop, protection method and effect settings under creative recipe v2. Existing configurations open with their requested ratios and effects. Earlier fixed-ratio crops migrate to Balanced. Preview and export use the same resolved crop and protection method.

## Important files

- Updated `PhotographyEngine/Analysis/SubjectAnalysis.swift`, `Composition/SmartComposition.swift`, `Effects/CreativeEffects.swift` and `Effects/CreativeProcessing.swift`.
- Updated the creative/edit models, renderer diagnostics, workspace controls and export metadata. All files are in `RacqeePhotographyLab/`.

## Build and outstanding verification

The final Debug iOS Simulator build passed with Xcode 26.6. The app retains Swift 6 and the iOS 17.0 minimum. The build reported the deprecated Core Image kernel initializer used for the small grain operation and the App Intents metadata extraction warning. All six bundled originals matched the SHA-256 manifest. Existing tests were preserved. Automated regression testing was deferred as requested.

Review visual strength at 50% and 100%, subject and racket edges, mask fallbacks, and cropped JPEG/PNG parity on a physical iPhone. Vision can miss rackets, balls and occluded limbs. Depth Blur simulates selective focus, and Motion Trail uses only the visible captured silhouette. The older iPhone rejection reason was unavailable because the prior build grouped those failures under one message.
