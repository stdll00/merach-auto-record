import XCTest
@testable import MerachAutoRecord

final class FTMSParserTests: XCTestCase {
    /// Flags 0x0044: speed (bit 0 = 0), cadence (bit 2), power (bit 6).
    /// Speed 25.00 km/h, cadence 160 half-rpm = 80 rpm, power 150 W.
    func testSpeedCadencePower() throws {
        let bytes: [UInt8] = [
            0x44, 0x00, // flags
            0xC4, 0x09, // speed 2500 * 0.01 = 25.00 km/h
            0xA0, 0x00, // cadence 160 * 0.5 = 80 rpm
            0x96, 0x00, // power 150 W
        ]
        let data = try FTMSParser.parse(bytes)
        XCTAssertEqual(data.speedKmh, 25.0)
        XCTAssertEqual(data.cadenceRpm, 80.0)
        XCTAssertEqual(data.powerWatts, 150)
        XCTAssertNil(data.totalDistanceMetres)
    }

    /// Flags 0x0874: speed, cadence, total distance, resistance, power,
    /// elapsed time — a typical full bike packet.
    func testFullPacket() throws {
        let bytes: [UInt8] = [
            0x74, 0x08, // flags
            0xE8, 0x03, // speed 1000 * 0.01 = 10.00 km/h
            0x78, 0x00, // cadence 120 * 0.5 = 60 rpm
            0xE8, 0x03, 0x00, // total distance 1000 m
            0x05, 0x00, // resistance 5
            0x64, 0x00, // power 100 W
            0x3C, 0x00, // elapsed 60 s
        ]
        let data = try FTMSParser.parse(bytes)
        XCTAssertEqual(data.speedKmh, 10.0)
        XCTAssertEqual(data.cadenceRpm, 60.0)
        XCTAssertEqual(data.totalDistanceMetres, 1000)
        XCTAssertEqual(data.resistanceLevel, 5)
        XCTAssertEqual(data.powerWatts, 100)
        XCTAssertEqual(data.elapsedTimeSeconds, 60)
    }

    /// Bit 0 set means "more data": instantaneous speed is NOT present,
    /// so the next bytes are the next flagged field (cadence here).
    func testMoreDataBitMeansNoSpeed() throws {
        let bytes: [UInt8] = [
            0x05, 0x00, // flags: bit 0 + bit 2 (cadence)
            0xA0, 0x00, // cadence 160 * 0.5 = 80 rpm
        ]
        let data = try FTMSParser.parse(bytes)
        XCTAssertNil(data.speedKmh)
        XCTAssertEqual(data.cadenceRpm, 80.0)
    }

    func testTooShortThrows() {
        XCTAssertThrowsError(try FTMSParser.parse([0x00]))
    }

    func testTruncatedThrows() {
        // Flags say cadence is present, but no cadence bytes follow.
        XCTAssertThrowsError(try FTMSParser.parse([0x04, 0x00]))
    }
}
