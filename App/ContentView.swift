import SwiftUI
import MerachAutoRecord

/// Minimal UI for the auto-record prototype (iOS app target — see
/// MerachAutoRecordApp.swift; NOT built by the SwiftPM CI job).
///
/// The screen shows what matters while riding: connection status,
/// recording state, live cadence / power / speed, and ride time.
final class RideViewModel: ObservableObject {
    @Published var statusText = "Idle"
    @Published var cadenceText = "— rpm"
    @Published var powerText = "— W"
    @Published var speedText = "— km/h"
    @Published var rideText = "0:00"
    @Published var summaryText = ""

    private let connection = BikeConnection()
    private let session = RideSession()
    private let healthKit = HealthKitSaver()

    func start() {
        connection.onData = { [weak self] data in
            guard let self else { return }
            DispatchQueue.main.async {
                self.session.ingest(data)
                self.update(from: data)
            }
        }
        connection.onStatus = { [weak self] status in
            DispatchQueue.main.async {
                self?.statusText = String(describing: status)
            }
        }
        connection.startScanning()
        statusText = "Scanning for FTMS bike…"
    }

    func finishRide() {
        guard let summary = session.finish() else { return }
        summaryText = "Ride: \(Int(summary.activeSeconds)) s active"
        healthKit.save(summary) { _ in }
    }

    private func update(from data: BikeData) {
        if let cadence = data.cadenceRpm { cadenceText = "\(Int(cadence)) rpm" }
        if let power = data.powerWatts { powerText = "\(power) W" }
        if let speed = data.speedKmh { speedText = String(format: "%.1f km/h", speed) }
        let seconds = Int(session.activeSeconds)
        rideText = "\(seconds / 60):\(String(format: "%02d", seconds % 60))"
        statusText = String(describing: session.state)
    }
}

struct ContentView: View {
    @StateObject private var model = RideViewModel()

    var body: some View {
        VStack(spacing: 16) {
            Text(model.statusText).font(.headline)
            Text(model.cadenceText).font(.largeTitle)
            Text(model.powerText).font(.title2)
            Text(model.speedText).font(.title2)
            Text("Ride time: \(model.rideText)").font(.title3)
            if !model.summaryText.isEmpty {
                Text(model.summaryText).font(.body)
            }
            Button("Start scanning") { model.start() }
                .buttonStyle(.borderedProminent)
            Button("Finish ride") { model.finishRide() }
                .buttonStyle(.bordered)
            Text("Just start pedalling — recording starts automatically.")
                .font(.footnote)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}
