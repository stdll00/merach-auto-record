# merach-auto-record

Zero-interaction ride recording for a MERACH fitness bike (S13 Pro).

## Goal

Put the iPad near the bike, just start pedalling, and the ride is
recorded automatically — no opening an app, no tapping Quick Start / Go.
That is what the MERACH app does **not** do, and why this prototype exists.

## How auto-record works

1. The app scans for Bluetooth FTMS (Fitness Machine Service, `0x1826`)
   and auto-connects to the bike.
2. It subscribes to Indoor Bike Data (`0x2AD2`, about 1 notification
   per second) and decodes speed, cadence, power, distance and energy.
3. **Auto-start:** recording starts when cadence > 0.
4. **Auto-pause:** recording pauses after 3 seconds with cadence == 0,
   and resumes when pedalling starts again.
5. **Finish:** tap "Finish ride" and the summary is saved to Apple
   Health as an indoor cycling workout.

## Status: prototype (v0.1)

- ✅ FTMS Indoor Bike Data parser, with unit tests using sample packets.
- ✅ Auto-start / auto-pause / resume session logic, with unit tests.
- ✅ CoreBluetooth manager: scan for FTMS, auto-connect, subscribe.
- ✅ HealthKit save (indoor cycling workout) on iOS.
- ✅ GitHub Actions CI: `swift build` + `swift test` on macOS.
- ⚠️ **Untested on a real S13 Pro.** The FTMS evidence so far is for
  the S26 / S26S (open FTMS, ~1 Hz Indoor Bike Data) and QZ's handling
  of MRK-S26C / S28 / S36C / S29C — no S13 Pro-specific code was found
  in QZ. The generic FTMS path *should* work, but the first real-bike
  test is still needed.
- ⚠️ **iOS background Bluetooth is the known hard part.** iOS can
  suspend a background app, so "iPad nearby, just pedal" may need the
  app in the foreground at first, or background-mode tuning. This
  prototype does not claim to have solved that yet.
- ⚠️ Only one app can hold the BLE connection to the bike at a time.
  **Close the MERACH app first** before using this one.

## Layout

```
Package.swift                  SwiftPM package (CI builds this)
Sources/MerachAutoRecord/
  BikeData.swift                Decoded FTMS sample
  FTMSParser.swift              Indoor Bike Data (0x2AD2) parser
  RideSession.swift             Auto-start / auto-pause / summary
  BikeConnection.swift          CoreBluetooth FTMS manager
  HealthKitSaver.swift          Save workout to Apple Health (iOS)
Tests/MerachAutoRecordTests/    Parser + session unit tests
App/                            iOS SwiftUI app (NOT built by CI yet)
.github/workflows/ci.yml       GitHub Actions: swift build + swift test
```

The `App/` folder is the iOS app target: it needs an Xcode project
that depends on this package, plus the HealthKit capability and
`bluetooth-central` background mode. See `App/MerachAutoRecordApp.swift`.

## Run it on iPhone / iPad

1. Open this package in Xcode (or add it to an iOS app project).
2. Enable HealthKit, add `NSHealthShareUsageDescription` and
   `NSHealthUpdateUsageDescription` to Info.plist.
3. Add `bluetooth-central` to `UIBackgroundModes`.
4. Close the MERACH app, run the app on your device, tap
   "Start scanning", then just start pedalling.

## CI

GitHub Actions is intended to run `swift build` and `swift test` on
`macos-14` for every push and pull request to `master`. The workflow
file (`.github/workflows/ci.yml`, in this checkout) is **not in the
repo yet**: the GitHub App used to push this code cannot create
workflow files (GitHub returns 403 for `.github/workflows/*`), so
please add that one file yourself via the GitHub web UI ("Add file" in
the repo) — after that, CI will run on the next push. The workflow
itself is ready and its YAML was validated locally.

Note on branches: this repo uses **`master`** as its working branch.
GitHub still lists `main` as the default branch in the repo settings,
but `main` does not exist — only `master` does. Pushes and CI target
`master`.

## References

- QZ (qdomyos-zwift), GPL — the open-source FTMS bridge that already
  auto-detects Merach bikes: https://github.com/cagnulein/qdomyos-zwift
- Bluetooth FTMS: Fitness Machine Service `0x1826`, Indoor Bike Data
  `0x2AD2`. Note the trap in the parser: flags bit 0 is inverted —
  instantaneous speed is present when bit 0 is *clear*.
