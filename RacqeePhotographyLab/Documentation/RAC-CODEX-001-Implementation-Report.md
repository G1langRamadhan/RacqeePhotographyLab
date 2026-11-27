# RAC-CODEX-001 v1.1 · Application foundation

**Technical Lead review · 27 November 2026**

## Task information

| Task | Phase | Implementation status |
| --- | --- | --- |
| LAB-DEV-001 · Project Initialization | 01 | Technical Review |
| LAB-DEV-002 · Benchmark Asset Management | 01 | Technical Review |
| LAB-DEV-003 · Photo Library & Import | 01 | Technical Review |

The review covers the independent app, original photo library and local import workflow. The wider Phase 01 exit gate also requires LAB-DEV-004 through LAB-DEV-006. This submission ends at LAB-DEV-003.

### Approved material and pre-implementation audit

Reviewed RAC-PRD-001 v1.0 (§§6.1, 12–13 and Phase 01), RAC-ART-001 v1.0 (§§4 and 18), RAC-TECH-001 v1.0 (§§1–4, 19, 20.1, 23–24, 26–27) and RAC-DEV-001 v1.0 (tasks 001–003, §§04–06). Git comparison with the supplied baseline confirms all four approved files are byte-identical.

The starter was an isolated Xcode project with one SwiftUI app target, a template view, Swift 5 language mode, default main-actor isolation, an iOS 26.5 minimum, and iPhone/iPad device families. It had automatic signing and an existing team and bundle identifier. Unit tests, UI tests and Git history were absent. The workspace contained no package references, production project references or Git remote.

All six input resources existed under `Resources/BenchmarkPhotos` with `.jpeg` extensions. The photo image sets in the asset catalog contained identical copies. SHA-256 and a local baseline commit (`d371765`) captured these inputs before the naming change. Xcode 26.6, Swift 6.3.3, the iOS 26.5 SDK and compatible iPhone simulators were available. The installed iOS simulator runtimes start at 18.3.

## Implemented capabilities

- The iPhone app runs offline. Its library shows six named benchmark thumbnails and separate imported photos. Tapping a row opens the orientation-correct preview, filename, ID, source type, format, encoded dimensions, display ratio, profile, orientation, byte size and digest.
- The native picker requests the current image representation. A successful import opens immediately. Reimporting the same filename gives each copy its own ID. The library restores imported records on launch.
- Loading, empty, missing-file, changed-source, bad-record and import-failure states have visible feedback. Library issues can be reloaded. Valid entries remain accessible when other entries fail.

## Files changed

Paths below start at the project root. App paths start inside `RacqeePhotographyLab/`.

| Change | Files |
| --- | --- |
| Repository and Xcode | Created `.gitignore`, `AGENTS.md`, `README.md` and the shared scheme at `RacqeePhotographyLab.xcodeproj/xcshareddata/xcschemes/RacqeePhotographyLab.xcscheme`. Modified `RacqeePhotographyLab.xcodeproj/project.pbxproj`. |
| App and presentation | Moved the entry point into `App/RacqeePhotographyLabApp.swift`. Replaced the starter `ContentView.swift` with `Features/PhotoLibrary/PhotoLibraryView.swift`, `PhotoLibraryViewModel.swift` and `PhotoDetailView.swift`. Removed the intermediate task 001 root view after wiring the library. |
| Model and services | Created `Models/PhotoAsset.swift`, `Services/PhotoImport/BenchmarkAssetLoader.swift`, `PhotoImageReader.swift`, `SourceContainerCheck.swift`, `PhotoImportService.swift`, `Services/FileStorage/LocalPhotoStorage.swift` and `PhotoImageCache.swift`. |
| Benchmark resources | Renamed the six resource extensions listed below to `.jpg` and added `Resources/BenchmarkPhotos/manifest.json`. Removed six redundant JPEGs and their seven catalog JSON files under `Assets.xcassets/Racqee Photo/`. |
| Tests | Created `Tests/Unit/FoundationTests.swift`, `BenchmarkTests.swift`, `Fixtures.swift`, `ImportTests.swift`, `Tests/UI/LibraryUITests.swift`, `PickerImportUITests.swift`, and three synthetic files in `Tests/Unit/PickerFixtures/` named `LabSample1.jpg`, `LabSample2.png`, `LabSample3.heic`. |
| Documentation | Created `Documentation/TechnicalDecisions/001-Source-Integrity.md` and this report. |

## Technical decisions

- Swift 6 language mode enables concurrency checking. The view model owns main-actor UI state. Actors perform library validation, source registration and derivative decoding off the UI actor.
- The source model contains metadata and relative references. Benchmarks resolve under the app bundle. Each imported UUID resolves under Application Support. A versioned JSON record and its source are published together through one same-volume directory rename.
- Image I/O reads actual file properties and applies orientation once while downsampling. Missing tags remain optional. A supplemental container check detects incomplete inputs the native decoder can display. Caches holds disposable oriented PNGs for the list and original preview.
- CryptoKit computes SHA-256 over file bytes in 256 KiB blocks. The manifest fixes the six input baselines. Imports retain a separate identity even when their hashes match. Further rationale is in the [source integrity decision](TechnicalDecisions/001-Source-Integrity.md).

## Benchmark inventory and original integrity

For **every row**, Image I/O reported JPEG, 4032 × 3024 source pixels, EXIF orientation **6**, and **Display P3**. Display dimensions are 3024 × 4032, or **3:4**. Source type is benchmark. The bundle-relative path is `BenchmarkPhotos/<filename>`. An import timestamp does not apply.

| Asset ID | Canonical filename | Bytes | Baseline and bundled SHA-256 |
| --- | --- | ---: | --- |
| RAC-BEN-001 | Jessey 01.jpg | 2,530,394 | `5c81e3158c4db7777f5beb960013da46be84ee911b8cd0080973713f168d306c` |
| RAC-BEN-002 | Jessey 02.jpg | 3,521,926 | `400698a650cb0ea7209d7b56a7bef58aab684b249bd718b2807292e96c015e6c` |
| RAC-BEN-003 | Jessey 03.jpg | 3,074,629 | `4f49b1704d7c6ff12416aae2bbf1423d71fe9f21881561c5408b9abdc92cc5d5` |
| RAC-BEN-004 | Joy 01.jpg | 2,864,851 | `53b86d8710078d826e32df35bca7c6acfc0d655a86b14c2e0821e4e3acd9582c` |
| RAC-BEN-005 | Joy 02.jpg | 2,889,054 | `2e4e67757b278360558760c7c9ad56c3f0021555a49e831e6555d461849e1aef` |
| RAC-BEN-006 | Joy 03.jpg | 2,825,195 | `f72e478fab35ac7d61b64b14167f19bbf46171a22b47101d66d130c86df64db4` |

Each supplied `.jpeg`, canonical `.jpg` and built bundle resource compared byte-for-byte equal. An independent read of EXIF IFD0 tag 274 found value 6 in all six files. Runtime checks compare the bundle files to the manifest before exposing the entries.

## Build results

| Verification | Destination | Result |
| --- | --- | --- |
| LAB-DEV-001 app build, hosted test and launch | iPhone 16 simulator, iOS 18.5 (22F77), arm64 | Passed |
| LAB-DEV-002 app build and eight tests | Same simulator | Passed |
| LAB-DEV-003 clean Debug build and tests | Same simulator | Passed · 19 tests |
| Release app build | Generic iOS device, arm64, signing disabled | Passed |

Xcode 26.6 (17F113) compiled against SDK 26.5 with an iOS 17.0 minimum. The dedicated simulator is named **Racqee Lab Verification**. The app retains automatic signing and the starter identifier `com.example.RacqeePhotographyLab`. The unsigned device build verifies compilation and linking.

Xcode reported skipped App Intents metadata extraction and a missing LLDB version snapshot during test setup. Early runs exposed an actor-isolation compile error in a test, an incorrect test expectation for EXIF, an unstable preview layout and incomplete-file validation. Corrected runs are reported above.

## Test results

**19 passed, 0 failed, 0 skipped** in the final clean run. The suite comprised 16 hosted tests and three UI tests, including the opt-in picker scenario. The local Xcode result bundle is at `/private/tmp/RacqeeLab-003-verified-BC7A.xcresult`. Physical-device and iOS 17 runtime checks were unexecuted.

| Suite | Cases exercised |
| --- | --- |
| FoundationTests | Host bundle identity and executable. |
| BenchmarkTests | Six canonical IDs, filenames, resource availability, real metadata, integrity after decoding, manifest errors, partial availability, known SHA-256 vector, all eight EXIF rotations and reflections using four distinct image corners. |
| ImportTests | JPEG/PNG/HEIC preservation, format detection independent of filename, restore through a new storage instance, duplicate filenames under concurrency, JSON round trip, malformed and future schemas, unsafe paths, changed metadata, missing/changed source, unsupported/animated/invalid/truncated images, temporary provider lifetime, cancellation, full-disk rollback and disposable cache recovery. |
| LibraryUITests | All six actual thumbnails and details, on-screen 3:4 image frame, encoded dimensions and digest field. Native picker cancellation returns to the intact library. |
| PickerImportUITests | System picker selection of three seeded formats, repeat JPEG with a distinct ID, termination and relaunch, all four new IDs restored, reopening a restored preview. |

After the picker run, the four saved files matched both their JSON digests and the seeded fixture bytes. Photos delivered the JPEG as `LabSample1.jpeg` although the seed was named `LabSample1.jpg`. The PNG and HEIC retained their supplied extensions. This observation applies to the local fixtures and simulator.

## Manual verification

1. Open `RacqeePhotographyLab.xcodeproj`, choose **RacqeePhotographyLab** and an iPhone simulator, then press **⌘R**. Confirm **Photo Library** appears. On a fresh install, **Imported Photos** shows **No imported photos**.
2. In **Benchmark Photos**, check all six filenames and IDs against the inventory. Scroll if needed. Check that each row shows the corresponding photograph.
3. Open every row and use the back button to return. Compare each preview with the same canonical file opened locally in Preview. For these sources, compare the upright player, court edges and complete portrait framing. Rotate the simulator with **Device → Rotate Left** and repeat one preview.
4. Scroll through **Source** and **Source integrity**. Compare format, 4032 × 3024 source pixels, 3:4 display ratio, orientation 6, Display P3, bytes and the complete SHA-256 against the inventory.
5. On a dedicated simulator, use the README seed command for the three synthetic images. Press **+**, select the image dated 1 January 2020, then repeat for 2 and 3 January. Check **Format** in each opened preview for JPEG, PNG and HEIC respectively. Check widths of 180, 240 and 300 pixels and a height of 120 pixels. Return to the list after each import.
6. Note the current imported IDs. Open **+** and choose **Cancel**. Confirm the same rows and IDs remain and that you can still open a benchmark.
7. Import the January 1 photo a second time. Confirm there are two entries with different UUIDs, the same byte count and the same digest. Reopen both.
8. In Xcode choose **Product → Stop**, then **⌘R** to relaunch the same installation. Scroll to **Imported Photos**. Verify all four UUIDs from this run, open each, and compare its dimensions and digest to the earlier values.
9. After browsing and importing, run the following from the project root to verify both working-tree and installed sources against the pre-implementation hashes. Replace the simulator UDID first.

```sh
RACQEE_SIM_UDID="YOUR-SIMULATOR-UDID"
RACQEE_APP_BUNDLE="$(xcrun simctl get_app_container "$RACQEE_SIM_UDID" com.example.RacqeePhotographyLab app)"
python3 - "$RACQEE_APP_BUNDLE" <<'PY'
import hashlib, json, pathlib, subprocess, sys
sources = pathlib.Path("RacqeePhotographyLab/Resources/BenchmarkPhotos")
installed = pathlib.Path(sys.argv[1]) / "BenchmarkPhotos"
manifest = json.loads((sources / "manifest.json").read_text())
for item in manifest["assets"]:
    file = sources / item["filename"]
    baseline = subprocess.check_output(["git", "show", f"d371765:{file.with_suffix('.jpeg')}"])
    assert baseline == file.read_bytes() == (installed / file.name).read_bytes(), file.name
    assert hashlib.sha256(baseline).hexdigest() == item["sha256"], file.name
    print(item["id"], file.name, "verified")
PY
```

10. **Physical iPhone checks.** Choose a provisioned iPhone, build and run, and repeat steps 2–8 using local JPEG, PNG and supported HEIC files from its Photos library. Check that only the system picker appears and that each original remains accessible in Photos. Compare color and orientation against Photos on the same display. Exercise repeated selection while monitoring responsiveness and memory in Xcode. These are the device-only review items from RAC-TECH-001 §24.6. Where applicable, exercise an unavailable or iCloud-only selection and verify the recovery message or successful system delivery.

## Acceptance criteria

| Task | Criterion | Result and evidence |
| --- | --- | --- |
| 001 | Independent project opens and builds | Passed · shared scheme and Debug/Release builds. |
| 001 | App launches | Passed · simulator UI tests. |
| 001 | Automated test target configured | Passed · hosted XCTest and XCUITest targets executed. |
| 001 | Independent of production, external packages and networking | Passed · project and source inspection. All imports use system frameworks or SDK-provided system libraries. |
| 002 | Six original resources load with stable IDs and filenames | Passed · runtime inventory matched the approved mapping. |
| 002 | Source bytes preserved and checksums available | Passed · pre-change Git objects, canonical files, manifest and bundle compared. |
| 002 | Accurate dimensions, orientation, format, profile and size | Passed · six runtime records and independent source inspection. |
| 002 | Understandable missing/invalid resource state | Passed · missing source, mismatched source and missing/invalid manifest tests. Valid entries remain accessible. |
| 003 | Six thumbnails visible and each selection opens | Passed · UI test checked each decoded thumbnail and detail. |
| 003 | Correct orientation and aspect ratio | Passed on simulator · all eight synthetic pixel layouts and six portrait screen frames. |
| 003 | JPEG, PNG and supported HEIC import | Passed on simulator · real system picker and local file-registration tests. |
| 003 | Preserve delivered representation | Passed · source bytes compared for three formats, including a provider-renamed JPEG. |
| 003 | Relaunch restores imported photos | Passed · UI process restart plus JSON/storage restoration tests. |
| 003 | Request only selected-photo access | Passed on simulator · native picker, final app plist and source inspection. Physical-device check pending. |
| 003 | Cancellation, repeated names, invalid inputs and storage failures | Passed · UI cancellation, concurrent/repeated import, malformed source, isolated record failures and simulated no-space tests. |

## Known limitations and unresolved decisions

- **Not verified on hardware.** Physical Photos behavior, iCloud delivery, display color, memory and real-device responsiveness require a provisioned iPhone. Disk exhaustion used an injected file-system error. Human visual review remains pending.
- **Minimum OS.** The deployment target is 17.0. Runtime tests used 18.5 because an iOS 17 simulator was unavailable. The Technical Lead still needs to confirm the eventual device matrix.
- **Restoration cost.** The app reads, validates and hashes each saved source at launch. Large-library startup time has not been measured. A damaged record is retained for recovery and reported in the library.
- **Integrity scope.** The digest identifies the exact file accepted by the app. Photos decides which representation it delivers. HEIC availability follows the installed system decoder.

## Specification deviations

The supplied resource extensions differed from the approved filenames. Renaming them resolved the discrepancy with identical contents. There are no outstanding requested departures from the approved scope. Image processing, comparison and export belong to later assigned tasks.

## Recommended next action

Technical Lead to reproduce the simulator run from the README and review the physical-iPhone checks, particularly Photos delivery, color and responsiveness, before assigning further work.
