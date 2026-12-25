import Foundation

// Only on iOS: HealthKit's workout APIs need iOS availability, and the
// macOS CI build should not depend on them.
#if canImport(HealthKit) && os(iOS)
import HealthKit

/// Saves a finished ride to Apple Health as an indoor cycling workout.
///
/// Guarded by `#if canImport(HealthKit)` so the package still builds and
/// tests on platforms without HealthKit (Linux CI, macOS without the
/// framework). On iOS this needs the HealthKit capability and the
/// `NSHealthShareUsageDescription` / `NSHealthUpdateUsageDescription`
/// keys in the app's Info.plist, plus the user granting write permission.
public final class HealthKitSaver {
    public enum SaveError: Swift.Error {
        case healthDataUnavailable
        case noStore
    }

    private let store = HKHealthStore()

    public init() {}

    public func save(_ summary: RideSummary, completion: @escaping (Result<Void, Swift.Error>) -> Void) {
        guard HKHealthStore.isHealthDataAvailable() else {
            completion(.failure(SaveError.healthDataUnavailable))
            return
        }
        let workoutType = HKObjectType.workoutType()
        let energyType = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)
        let distanceType = HKObjectType.quantityType(forIdentifier: .distanceCycling)
        let typesToShare: Set<HKSampleType> = Set([
            workoutType,
            energyType,
            distanceType,
        ].compactMap { $0 })
        store.requestAuthorization(toShare: typesToShare, read: []) { [weak self] success, error in
            guard let self else { return }
            if let error {
                completion(.failure(error))
                return
            }
            guard success else {
                completion(.failure(SaveError.noStore))
                return
            }
            var metadata: [String: Any] = ["MerachAutoRecord": true]
            if let maxPower = summary.maxPowerWatts {
                metadata["MaxPowerWatts"] = maxPower
            }
            let workout = HKWorkout(
                activityType: .cycling,
                start: summary.startedAt,
                end: summary.finishedAt ?? summary.startedAt.addingTimeInterval(summary.activeSeconds),
                duration: summary.activeSeconds,
                totalEnergyBurned: summary.caloriesKcal.map {
                    HKQuantity(unit: .kilocalorie(), doubleValue: $0)
                },
                totalDistance: summary.distanceMetres.map {
                    HKQuantity(unit: .meter(), doubleValue: $0)
                },
                metadata: metadata
            )
            self.store.save(workout) { success, error in
                if let error {
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
        }
    }
}

#else

/// Stub used on platforms without HealthKit. The ride summary is still
/// produced by ``RideSession``; saving is simply unavailable there.
public final class HealthKitSaver {
    public enum SaveError: Swift.Error {
        case healthDataUnavailable
    }

    public init() {}

    public func save(_ summary: RideSummary, completion: @escaping (Result<Void, Swift.Error>) -> Void) {
        completion(.failure(SaveError.healthDataUnavailable))
    }
}

#endif
