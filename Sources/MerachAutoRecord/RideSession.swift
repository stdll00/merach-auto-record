import Foundation

/// Zero-interaction ride recording.
///
/// The rule the user asked for:
///   * start recording automatically when cadence > 0 (pedalling starts)
///   * pause automatically after 3 seconds with cadence == 0 (pedalling stops)
///   * resume automatically when pedalling starts again
///   * finish explicitly, producing a ride summary
///
/// `now` is injectable so the pause timing is unit-testable without
/// waiting in real time.
public final class RideSession {
    public enum State: Equatable {
        case idle
        case recording
        case paused
        case finished
    }

    /// Seconds of zero cadence before a recording ride auto-pauses.
    public static let autoPauseAfterSeconds: TimeInterval = 3

    public private(set) var state: State = .idle
    public private(set) var startedAt: Date?
    public private(set) var finishedAt: Date?
    /// Active (pedalling) time in seconds, excluding pauses.
    public private(set) var activeSeconds: TimeInterval = 0
    public private(set) var sampleCount: Int = 0
    public private(set) var lastData: BikeData?
    public private(set) var maxPowerWatts: Int?

    private var lastSampleAt: Date?
    private var zeroCadenceSince: Date?
    private var startDistanceMetres: Double?
    private var lastDistanceMetres: Double?
    private var startEnergyKcal: Double?
    private var lastEnergyKcal: Double?

    private let now: () -> Date

    public init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    /// Feed one decoded FTMS notification into the session.
    public func ingest(_ data: BikeData) {
        let t = now()
        sampleCount += 1
        lastData = data
        if let power = data.powerWatts {
            maxPowerWatts = max(maxPowerWatts ?? power, power)
        }

        switch state {
        case .idle:
            guard (data.cadenceRpm ?? 0) > 0 else { return }
            start(at: t, with: data)
        case .recording:
            advanceActiveTime(to: t)
            if let distance = data.totalDistanceMetres { lastDistanceMetres = distance }
            if let energy = data.totalEnergyKcal { lastEnergyKcal = energy }
            if (data.cadenceRpm ?? 0) <= 0 {
                if zeroCadenceSince == nil { zeroCadenceSince = t }
                if let since = zeroCadenceSince, t.timeIntervalSince(since) >= Self.autoPauseAfterSeconds {
                    state = .paused
                }
            } else {
                zeroCadenceSince = nil
            }
            lastSampleAt = t
        case .paused:
            guard (data.cadenceRpm ?? 0) > 0 else { return }
            state = .recording
            zeroCadenceSince = nil
            lastSampleAt = t
        case .finished:
            return
        }
    }

    /// Finish the ride and return its summary. No-op if never started.
    @discardableResult
    public func finish() -> RideSummary? {
        guard state != .idle, let startedAt else { return nil }
        if state == .recording { advanceActiveTime(to: now()) }
        finishedAt = now()
        state = .finished
        return summary(startedAt: startedAt)
    }

    public func summary(startedAt: Date? = nil) -> RideSummary {
        let start = startedAt ?? self.startedAt ?? now()
        let distance: Double?
        if let startD = startDistanceMetres, let lastD = lastDistanceMetres {
            distance = max(0, lastD - startD)
        } else {
            distance = nil
        }
        let energy: Double?
        if let startE = startEnergyKcal, let lastE = lastEnergyKcal {
            energy = max(0, lastE - startE)
        } else {
            energy = nil
        }
        return RideSummary(
            startedAt: start,
            finishedAt: finishedAt,
            activeSeconds: activeSeconds,
            sampleCount: sampleCount,
            distanceMetres: distance,
            caloriesKcal: energy,
            maxPowerWatts: maxPowerWatts
        )
    }

    private func start(at t: Date, with data: BikeData) {
        state = .recording
        startedAt = t
        lastSampleAt = t
        zeroCadenceSince = nil
        startDistanceMetres = data.totalDistanceMetres
        lastDistanceMetres = data.totalDistanceMetres
        startEnergyKcal = data.totalEnergyKcal
        lastEnergyKcal = data.totalEnergyKcal
    }

    private func advanceActiveTime(to t: Date) {
        guard let last = lastSampleAt else { lastSampleAt = t; return }
        // Cap the step so a long gap (e.g. app suspended) does not
        // inflate active time. FTMS notifies about once per second.
        activeSeconds += min(max(0, t.timeIntervalSince(last)), 5)
        lastSampleAt = t
    }
}

/// Summary produced when a ride finishes.
public struct RideSummary: Equatable {
    public var startedAt: Date
    public var finishedAt: Date?
    public var activeSeconds: TimeInterval
    public var sampleCount: Int
    public var distanceMetres: Double?
    public var caloriesKcal: Double?
    public var maxPowerWatts: Int?
}
