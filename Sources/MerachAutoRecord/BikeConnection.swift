import Foundation

#if canImport(CoreBluetooth)
import CoreBluetooth

/// CoreBluetooth link to a fitness bike exposing FTMS (service 0x1826).
///
/// Flow: scan for the FTMS service -> auto-connect on discovery ->
/// discover the Indoor Bike Data characteristic (0x2AD2) -> subscribe to
/// notifications -> decode each notification with ``FTMSParser`` and hand
/// it to ``onData``.
///
/// Only one app can hold the BLE connection to the bike at a time, so
/// close the MERACH app (and any other cycling app) before using this one.
/// iOS background Bluetooth is the known hard part: see README.md.
/// This class is deliberately not used by the unit tests — they test the
/// parser and session logic, which do not need a radio.
public final class BikeConnection: NSObject {
    public enum Status: Equatable {
        case idle
        case scanning
        case connecting
        case connected
        case disconnected
    }

    public var onData: ((BikeData) -> Void)?
    public var onStatus: ((Status) -> Void)?

    private var central: CBCentralManager?
    private var peripheral: CBPeripheral?
    public private(set) var status: Status = .idle {
        didSet { onStatus?(status) }
    }

    private static let ftmsService = CBUUID(string: "0x1826")
    private static let indoorBikeData = CBUUID(string: "0x2AD2")

    public override init() {
        super.init()
    }

    public func startScanning() {
        status = .scanning
        central = CBCentralManager(delegate: self, queue: nil)
    }

    public func stop() {
        if let peripheral, let central {
            central.cancelPeripheralConnection(peripheral)
        }
        central?.stopScan()
        status = .idle
    }
}

extension BikeConnection: CBCentralManagerDelegate {
    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central.state == .poweredOn else {
            status = .disconnected
            return
        }
        central.scanForPeripherals(withServices: [Self.ftmsService], options: nil)
    }

    public func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        // First FTMS bike found wins — the user's bike should be the only
        // FTMS device nearby. A name filter can be added later if needed.
        self.peripheral = peripheral
        status = .connecting
        central.stopScan()
        central.connect(peripheral, options: nil)
    }

    public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        status = .connected
        peripheral.delegate = self
        peripheral.discoverServices([Self.ftmsService])
    }

    public func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: Error?
    ) {
        status = .disconnected
        // Auto-reconnect: the bike may have gone to sleep between rides.
        startScanning()
    }
}

extension BikeConnection: CBPeripheralDelegate {
    public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let service = peripheral.services?.first(where: { $0.uuid == Self.ftmsService }) else { return }
        peripheral.discoverCharacteristics([Self.indoorBikeData], for: service)
    }

    public func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: Error?
    ) {
        guard let characteristic = service.characteristics?.first(where: { $0.uuid == Self.indoorBikeData }) else { return }
        peripheral.setNotifyValue(true, for: characteristic)
    }

    public func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        guard let value = characteristic.value else { return }
        do {
            let data = try FTMSParser.parse([UInt8](value))
            onData?(data)
        } catch {
            // A malformed notification must not kill the connection;
            // the next ~1 Hz notification will follow.
        }
    }
}

#else

/// Stub used on platforms without CoreBluetooth (e.g. Linux CI).
/// The parser and session logic still build and test there.
public final class BikeConnection {
    public enum Status: Equatable {
        case idle
        case scanning
        case connecting
        case connected
        case disconnected
    }

    public var onData: ((BikeData) -> Void)?
    public var onStatus: ((Status) -> Void)?
    public private(set) var status: Status = .idle

    public init() {}
    public func startScanning() { status = .scanning }
    public func stop() { status = .idle }
}

#endif
