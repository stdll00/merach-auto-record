import Foundation

/// One decoded Indoor Bike Data notification from a fitness bike.
///
/// All values are optional because the FTMS flags field decides which
/// fields a given bike actually sends. A MERACH bike is expected to send
/// speed, cadence, distance, resistance, power and elapsed time; other
/// fields may be absent.
public struct BikeData: Equatable {
    public var speedKmh: Double?
    public var averageSpeedKmh: Double?
    /// Instantaneous cadence in revolutions per minute.
    public var cadenceRpm: Double?
    public var averageCadenceRpm: Double?
    /// Total distance reported by the bike, in metres.
    public var totalDistanceMetres: Double?
    public var resistanceLevel: Int?
    /// Instantaneous power in watts.
    public var powerWatts: Int?
    public var averagePowerWatts: Int?
    /// Total energy reported by the bike, in kilocalories.
    public var totalEnergyKcal: Double?
    public var heartRateBpm: Int?
    public var elapsedTimeSeconds: Int?

    public init(
        speedKmh: Double? = nil,
        averageSpeedKmh: Double? = nil,
        cadenceRpm: Double? = nil,
        averageCadenceRpm: Double? = nil,
        totalDistanceMetres: Double? = nil,
        resistanceLevel: Int? = nil,
        powerWatts: Int? = nil,
        averagePowerWatts: Int? = nil,
        totalEnergyKcal: Double? = nil,
        heartRateBpm: Int? = nil,
        elapsedTimeSeconds: Int? = nil
    ) {
        self.speedKmh = speedKmh
        self.averageSpeedKmh = averageSpeedKmh
        self.cadenceRpm = cadenceRpm
        self.averageCadenceRpm = averageCadenceRpm
        self.totalDistanceMetres = totalDistanceMetres
        self.resistanceLevel = resistanceLevel
        self.powerWatts = powerWatts
        self.averagePowerWatts = averagePowerWatts
        self.totalEnergyKcal = totalEnergyKcal
        self.heartRateBpm = heartRateBpm
        self.elapsedTimeSeconds = elapsedTimeSeconds
    }
}
