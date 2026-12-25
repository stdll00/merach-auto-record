import SwiftUI
import MerachAutoRecord

/// App entry point (iOS app target — NOT built by the SwiftPM CI job).
///
/// To run on an iPhone/iPad in Xcode:
///   1. Create a new iOS App project, or add these files to an Xcode
///      project, and add this package as a local package dependency.
///   2. Enable the HealthKit capability and add
///      `NSHealthShareUsageDescription` / `NSHealthUpdateUsageDescription`
///      to Info.plist.
///   3. Add `bluetooth-central` to `UIBackgroundModes` in Info.plist for
///      background Bluetooth (see README.md — iOS may still suspend the
///      app; this is the known limitation, not a bug in this code).
///   4. Close the MERACH app first — only one app can hold the BLE
///      connection to the bike at a time.
@main
struct MerachAutoRecordApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
