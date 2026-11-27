# Racqee Photography Lab

An independent native iPhone prototype for validating photography workflows on-device.

Open `RacqeePhotographyLab.xcodeproj`, select the shared `RacqeePhotographyLab` scheme and choose an iPhone running iOS 17 or later. Press **⌘R** to run and **⌘U** to test. Simulator builds use local signing. For a physical iPhone, select a team and provision the bundle identifier in Signing & Capabilities.

The project uses Swift 6 language mode, SwiftUI and Apple SDKs. The approved v1.0 requirements are in `RacqeePhotographyLab/Documentation`.

## Photo library

The library opens six read-only benchmarks. Tap a row to inspect the original preview, source metadata and SHA-256. Use **+** to import a still photograph. A successful import opens its preview. The app keeps the file representation Photos supplies, along with a local, versioned JSON record.

## Reproduce the simulator tests

Use a dedicated iPhone simulator with the English-language system picker. The ordinary scheme runs the core and library UI tests. The opt-in picker test selects three synthetic photographs by their embedded January 2020 dates, repeats a selection and relaunches the app.

From the project directory, substitute the UDID shown by `xcrun simctl list devices available` and boot that simulator. Seed it once.

```sh
RACQEE_SIM_UDID="YOUR-SIMULATOR-UDID"
xcrun simctl bootstatus "$RACQEE_SIM_UDID" -b
xcrun simctl addmedia "$RACQEE_SIM_UDID" Tests/Unit/PickerFixtures/LabSample*
env TEST_RUNNER_RACQEE_PICKER_FIXTURES=1 xcodebuild test \
  -project RacqeePhotographyLab.xcodeproj -scheme RacqeePhotographyLab \
  -destination "platform=iOS Simulator,id=$RACQEE_SIM_UDID" \
  -parallel-testing-enabled NO
```

The [implementation report](RacqeePhotographyLab/Documentation/RAC-CODEX-001-Implementation-Report.md) contains the measured benchmark inventory, acceptance results and manual iPhone checks.
