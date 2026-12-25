import XCTest
@testable import MerachAutoRecord

final class RideSessionTests: XCTestCase {
    private func data(cadence: Double, power: Int = 100, distance: Double? = nil) -> BikeData {
        BikeData(cadenceRpm: cadence, totalDistanceMetres: distance, powerWatts: power)
    }

    func testIdleUntilPedallingStarts() {
        var t = Date(timeIntervalSince1970: 0)
        let session = RideSession(now: { t })
        session.ingest(data(cadence: 0))
        XCTAssertEqual(session.state, .idle)
        session.ingest(data(cadence: 60))
        XCTAssertEqual(session.state, .recording)
    }

    func testAutoPauseAfterThreeSecondsOfZeroCadence() {
        var t = Date(timeIntervalSince1970: 0)
        let session = RideSession(now: { t })
        session.ingest(data(cadence: 60))
        XCTAssertEqual(session.state, .recording)
        t = t.addingTimeInterval(1)
        session.ingest(data(cadence: 0))
        XCTAssertEqual(session.state, .recording)
        t = t.addingTimeInterval(2)
        session.ingest(data(cadence: 0))
        XCTAssertEqual(session.state, .recording)
        t = t.addingTimeInterval(1) // 3 s after zero cadence started
        session.ingest(data(cadence: 0))
        XCTAssertEqual(session.state, .paused)
    }

    func testResumeOnPedallingAfterPause() {
        var t = Date(timeIntervalSince1970: 0)
        let session = RideSession(now: { t })
        session.ingest(data(cadence: 60))
        t = t.addingTimeInterval(1)
        session.ingest(data(cadence: 0))
        t = t.addingTimeInterval(3)
        session.ingest(data(cadence: 0))
        XCTAssertEqual(session.state, .paused)
        t = t.addingTimeInterval(10)
        session.ingest(data(cadence: 70))
        XCTAssertEqual(session.state, .recording)
    }

    func testFinishProducesSummaryWithDistance() {
        var t = Date(timeIntervalSince1970: 0)
        let session = RideSession(now: { t })
        session.ingest(data(cadence: 60, distance: 0))
        t = t.addingTimeInterval(2)
        session.ingest(data(cadence: 60, distance: 20))
        let summary = session.finish()
        XCTAssertNotNil(summary)
        XCTAssertEqual(summary?.distanceMetres, 20)
        XCTAssertEqual(summary?.maxPowerWatts, 100)
        XCTAssertEqual(session.state, .finished)
    }

    func testFinishWithoutRideReturnsNil() {
        let session = RideSession(now: { Date(timeIntervalSince1970: 0) })
        XCTAssertNil(session.finish())
    }
}
