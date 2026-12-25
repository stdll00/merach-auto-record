import Foundation

/// Parser for the Bluetooth FTMS Indoor Bike Data characteristic (0x2AD2).
///
/// Layout (Bluetooth SIG Fitness Machine Service, little-endian):
///   flags: uint16
///   then, in this fixed order, each field whose flag bit is set:
///     instantaneous speed   uint16, 0.01 km/h
///     average speed         uint16, 0.01 km/h
///     instantaneous cadence uint16, 0.5 rpm
///     average cadence       uint16, 0.5 rpm
///     total distance        uint24, 1 m
///     resistance level      sint16
///     instantaneous power   sint16, 1 W
///     average power         sint16, 1 W
///     expended energy       uint16 total (kcal), uint16/hour, uint8/minute
///     heart rate            uint8, bpm
///     metabolic equivalent  uint8, 0.1 MET
///     elapsed time          uint16, seconds
///     remaining time        uint16, seconds
///
/// The one trap: flags bit 0 ("More Data") is inverted. Instantaneous
/// speed is present when bit 0 is *clear* (0), not when it is set.
/// All other bits follow the normal rule: 1 means the field is present.
public enum FTMSParser {
    public enum Error: Swift.Error, Equatable {
        case tooShort
        case truncated(field: String)
    }

    public static func parse(_ bytes: [UInt8]) throws -> BikeData {
        guard bytes.count >= 2 else { throw Error.tooShort }
        let flags = UInt16(bytes[0]) | (UInt16(bytes[1]) << 8)
        var offset = 2
        var data = BikeData()

        func need(_ count: Int, _ field: String) throws {
            guard bytes.count >= offset + count else { throw Error.truncated(field: field) }
        }
        func readU16() throws -> UInt16 {
            try need(2, "uint16")
            defer { offset += 2 }
            return UInt16(bytes[offset]) | (UInt16(bytes[offset + 1]) << 8)
        }
        func readS16() throws -> Int16 {
            Int16(bitPattern: try readU16())
        }
        func readU24() throws -> UInt32 {
            try need(3, "uint24")
            defer { offset += 3 }
            return UInt32(bytes[offset]) | (UInt32(bytes[offset + 1]) << 8) | (UInt32(bytes[offset + 2]) << 16)
        }
        func readU8() throws -> UInt8 {
            try need(1, "uint8")
            defer { offset += 1 }
            return bytes[offset]
        }

        // Bit 0 inverted: speed present when the bit is 0.
        if flags & 0x0001 == 0 {
            data.speedKmh = Double(try readU16()) / 100.0
        }
        if flags & 0x0002 != 0 {
            data.averageSpeedKmh = Double(try readU16()) / 100.0
        }
        if flags & 0x0004 != 0 {
            data.cadenceRpm = Double(try readU16()) / 2.0
        }
        if flags & 0x0008 != 0 {
            data.averageCadenceRpm = Double(try readU16()) / 2.0
        }
        if flags & 0x0010 != 0 {
            data.totalDistanceMetres = Double(try readU24())
        }
        if flags & 0x0020 != 0 {
            data.resistanceLevel = Int(try readS16())
        }
        if flags & 0x0040 != 0 {
            data.powerWatts = Int(try readS16())
        }
        if flags & 0x0080 != 0 {
            data.averagePowerWatts = Int(try readS16())
        }
        if flags & 0x0100 != 0 {
            // Total energy (kcal), energy per hour, energy per minute.
            data.totalEnergyKcal = Double(try readU16())
            _ = try readU16()
            _ = try readU8()
        }
        if flags & 0x0200 != 0 {
            data.heartRateBpm = Int(try readU8())
        }
        if flags & 0x0400 != 0 {
            _ = try readU8() // Metabolic equivalent, 0.1 MET — not used yet.
        }
        if flags & 0x0800 != 0 {
            data.elapsedTimeSeconds = Int(try readU16())
        }
        if flags & 0x1000 != 0 {
            _ = try readU16() // Remaining time — not used yet.
        }
        return data
    }
}
