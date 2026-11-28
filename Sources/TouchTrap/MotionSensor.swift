import Foundation
import IOKit
import IOKit.hid

/// Reads the MacBook's built-in motion sensor (the accelerometer inside Apple
/// Silicon MacBooks) and reports sudden movements — a tap, knock, push or bump
/// on the body. Gravity is filtered out, so only real disturbances count.
@MainActor
final class MotionSensor {
    /// Called on the main thread with the strength of the jolt (in g).
    var onJolt: ((Double) -> Void)?
    /// Minimum jolt (in g) that counts as a touch. At rest the sensor jitters up to
    /// ~0.0016 g (averaged), so this sits just above that: the gentlest touch counts.
    var threshold: Double = 0.0025
    /// Temporarily raises the bar (e.g. while our own sound is playing).
    var ignoreUntil: TimeInterval = 0
    var boost: Double = 1

    private var manager: IOHIDManager?
    private let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 64)
    private var gravity = SIMD3<Double>(0, 0, 0)
    private var noise: Double = 0.001
    private var samples = 0
    private var recent: [Double] = []
    /// Number of readings received since `start()`.
    var readingCount: Int { samples }

    /// True if this Mac has the sensor.
    static var isAvailable: Bool { !drivers().isEmpty }

    func start() -> Bool {
        guard manager == nil else { return true }
        Self.switchOn()
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(m, [kIOHIDPrimaryUsagePageKey: 0xFF00, kIOHIDPrimaryUsageKey: 3] as CFDictionary)
        guard IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone)) == kIOReturnSuccess else {
            Self.restoreOriginal()
            return false
        }
        let devices = (IOHIDManagerCopyDevices(m) as? Set<IOHIDDevice>) ?? []
        guard !devices.isEmpty else {
            IOHIDManagerClose(m, IOOptionBits(kIOHIDOptionsTypeNone))
            Self.restoreOriginal()
            return false
        }
        let context = Unmanaged.passUnretained(self).toOpaque()
        for device in devices {
            IOHIDDeviceSetProperty(device, "ReportInterval" as CFString, 10_000 as CFNumber)
            IOHIDDeviceRegisterInputReportCallback(device, buffer, 64, { context, _, _, _, _, report, length in
                guard let context, length >= 18 else { return }
                let sensor = Unmanaged<MotionSensor>.fromOpaque(context).takeUnretainedValue()
                func axis(_ o: Int) -> Double {
                    Double(Int32(bitPattern: UInt32(report[o]) | UInt32(report[o + 1]) << 8
                                 | UInt32(report[o + 2]) << 16 | UInt32(report[o + 3]) << 24)) / 65536
                }
                let a = SIMD3(axis(6), axis(10), axis(14))
                MainActor.assumeIsolated { sensor.handle(a) }
            }, context)
        }
        IOHIDManagerScheduleWithRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        manager = m
        samples = 0
        recent = []
        return true
    }

    func stop() {
        if let m = manager {
            IOHIDManagerUnscheduleFromRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            IOHIDManagerClose(m, IOOptionBits(kIOHIDOptionsTypeNone))
            manager = nil
        }
        Self.restoreOriginal()
    }

    private func handle(_ a: SIMD3<Double>) {
        samples += 1
        if samples == 1 { gravity = a }
        // Slowly track gravity (orientation); what's left is movement.
        gravity += (a - gravity) * 0.02
        let d = a - gravity
        // Average the last 3 readings (30 ms) so one noisy reading can't count as a touch.
        recent.append((d * d).sum().squareRoot())
        if recent.count > 3 { recent.removeFirst() }
        let jolt = recent.reduce(0, +) / Double(recent.count)
        guard samples > 50 else { return }          // let the filter settle (~0.5 s)
        let limit = max(threshold, noise * 3) * boost
        if jolt > limit {
            if ProcessInfo.processInfo.systemUptime >= ignoreUntil { onJolt?(jolt) }
        } else {
            noise += (jolt - noise) * 0.005           // learn the quiet background level
        }
    }

    // MARK: - Sensor driver

    private static func drivers() -> [io_service_t] {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("AppleSPUHIDDriver"), &iterator) == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(iterator) }
        var found: [io_service_t] = []
        while case let service = IOIteratorNext(iterator), service != 0 {
            let page = IORegistryEntryCreateCFProperty(service, "PrimaryUsagePage" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Int
            let usage = IORegistryEntryCreateCFProperty(service, "PrimaryUsage" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Int
            if page == 0xFF00 && usage == 3 { found.append(service) } else { IOObjectRelease(service) }
        }
        return found
    }

    // MARK: - Leaving the Mac exactly as we found it
    //
    // TouchTrap changes three settings on the accelerometer driver, and nothing else:
    //   ReportInterval                — how often it reports (readable)
    //   SensorPropertyReportingState  — reporting on/off  (write-only)
    //   SensorPropertyPowerState      — power on/off      (write-only)
    // Before the first change, the original ReportInterval is saved to disk. On Stop,
    // on Quit, and on the next launch after a crash or force quit, it is put back.
    // If the sensor was off before (ReportInterval 0, macOS's normal resting state),
    // its two switches are turned back off too; if something else was already
    // using it, they are left on, exactly as they were.

    private static let savedKey = "accelOriginalReportInterval"

    /// Saves the original setting (once), then switches only the accelerometer on.
    private static func switchOn() {
        let services = drivers()
        defer { services.forEach { IOObjectRelease($0) } }
        guard !services.isEmpty else { return }
        if UserDefaults.standard.object(forKey: savedKey) == nil {
            let original = IORegistryEntryCreateCFProperty(services[0], "ReportInterval" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? Int ?? 0
            UserDefaults.standard.set(original, forKey: savedKey)
            UserDefaults.standard.synchronize()   // on disk before we touch anything
        }
        for service in services {
            set(service, "SensorPropertyReportingState", 1)
            set(service, "SensorPropertyPowerState", 1)
            set(service, "ReportInterval", 10_000)
        }
    }

    /// Puts the accelerometer back exactly as it was. Safe to call any time;
    /// does nothing if TouchTrap hasn't changed it.
    static func restoreOriginal() {
        guard let original = UserDefaults.standard.object(forKey: savedKey) as? Int else { return }
        for service in drivers() {
            set(service, "ReportInterval", original)
            if original == 0 {
                set(service, "SensorPropertyReportingState", 0)
                set(service, "SensorPropertyPowerState", 0)
            }
            IOObjectRelease(service)
        }
        UserDefaults.standard.removeObject(forKey: savedKey)
        UserDefaults.standard.synchronize()
    }

    private static func set(_ service: io_service_t, _ key: String, _ value: Int) {
        IORegistryEntrySetCFProperty(service, key as CFString, value as CFNumber)
    }
}
