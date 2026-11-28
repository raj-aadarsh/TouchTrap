import AppKit
import AVFoundation
import IOKit.ps
import UniformTypeIdentifiers

/// The trap: arms after a short delay, then plays the chosen sound whenever
/// someone touches the keyboard, trackpad or mouse, or unplugs the charger.
/// A fresh touch restarts the sound from the beginning.
@MainActor
final class Trap: ObservableObject {
    enum State: Equatable { case off, arming(Int), armed, ringing }

    @Published private(set) var state: State = .off
    @Published private(set) var soundName = "Siren"
    @Published private(set) var previewing = false

    static let armDelay = 5
    var onStateChange: ((State) -> Void)?

    private var player: AVAudioPlayer?
    private var soundURL: URL?
    private var scopedURL: URL?
    private var pollTimer: Timer?
    private var countdownTimer: Timer?
    private var inBurst = true
    private var lastPowerSource: String?
    private var powerCheck: TimeInterval = 0
    private let playerDelegate = PlayerDelegate()

    /// Input types that count as "someone touched the Mac".
    private static let touchEvents: [CGEventType] = [
        .keyDown, .flagsChanged, .mouseMoved, .leftMouseDown, .rightMouseDown, .otherMouseDown,
        .leftMouseDragged, .rightMouseDragged, .scrollWheel,
    ]

    init() {
        playerDelegate.onFinish = { [weak self] in
            MainActor.assumeIsolated { self?.soundFinished() }
        }
        restoreSound()
    }

    // MARK: - Arming

    var isActive: Bool { state != .off }

    func toggle() { isActive ? stop() : start() }

    func start() {
        stopPreview()
        var remaining = Self.armDelay
        set(.arming(remaining))
        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self else { return timer.invalidate() }
                remaining -= 1
                if remaining <= 0 {
                    timer.invalidate()
                    self.arm()
                } else {
                    self.set(.arming(remaining))
                }
            }
        }
    }

    func stop() {
        countdownTimer?.invalidate()
        pollTimer?.invalidate()
        pollTimer = nil
        player?.stop()
        set(.off)
    }

    private func arm() {
        // Ignore whatever input is in progress right now; only a fresh touch counts.
        inBurst = true
        lastPowerSource = Self.powerSource()
        set(.armed)
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
    }

    /// Checks how long ago the last input happened. A touch after a short quiet
    /// gap is a new touch; continuous typing or moving counts as one.
    private func poll() {
        let idle = Self.touchEvents
            .map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) }
            .min() ?? .infinity
        if idle < 0.2 {
            if !inBurst {
                inBurst = true
                trigger()
            }
        } else if idle > 0.4 {
            inBurst = false
        }

        // Charger pulled out?
        powerCheck += 0.1
        if powerCheck >= 1 {
            powerCheck = 0
            let source = Self.powerSource()
            if lastPowerSource == kIOPSACPowerValue, source == kIOPSBatteryPowerValue { trigger() }
            lastPowerSource = source
        }
    }

    private func trigger() {
        guard state == .armed || state == .ringing else { return }
        guard let player = makePlayer() else { return }
        player.currentTime = 0
        player.volume = 1
        player.play()
        set(.ringing)
    }

    private func soundFinished() {
        if previewing { previewing = false }
        if state == .ringing { set(.armed) }
    }

    private func set(_ s: State) {
        state = s
        onStateChange?(s)
    }

    private static func powerSource() -> String? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else { return nil }
        return IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?
    }

    // MARK: - Sound

    /// The project's Sounds folder (recorded at build time), falling back to the bundled copy.
    var soundsFolder: URL {
        if let path = Bundle.main.object(forInfoDictionaryKey: "TTSoundsFolder") as? String,
           FileManager.default.fileExists(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        return Bundle.main.resourceURL!.appendingPathComponent("Sounds")
    }

    private var bundledDefault: URL? {
        Bundle.main.resourceURL?.appendingPathComponent("Sounds/Siren.wav")
    }

    func chooseSound() {
        stopPreview()
        let panel = NSOpenPanel()
        panel.title = "Choose a TouchTrap sound"
        panel.prompt = "Use This Sound"
        panel.allowedContentTypes = [.audio]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.directoryURL = soundsFolder
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if let bookmark = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(bookmark, forKey: "soundBookmark")
        }
        useSound(url, scoped: true)
    }

    private func restoreSound() {
        if let data = UserDefaults.standard.data(forKey: "soundBookmark") {
            var stale = false
            if let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &stale),
               FileManager.default.fileExists(atPath: url.path) || url.startAccessingSecurityScopedResource() {
                useSound(url, scoped: true)
                return
            }
        }
        if let url = bundledDefault { useSound(url, scoped: false) }
    }

    private func useSound(_ url: URL, scoped: Bool) {
        scopedURL?.stopAccessingSecurityScopedResource()
        scopedURL = nil
        if scoped, url.startAccessingSecurityScopedResource() { scopedURL = url }
        soundURL = url
        soundName = url.deletingPathExtension().lastPathComponent
        player = nil
        _ = makePlayer()
    }

    private func makePlayer() -> AVAudioPlayer? {
        if let player { return player }
        guard let url = soundURL, let p = try? AVAudioPlayer(contentsOf: url) else { return nil }
        p.delegate = playerDelegate
        p.prepareToPlay()
        player = p
        return p
    }

    func togglePreview() {
        guard !isActive, let player = makePlayer() else { return }
        if previewing {
            stopPreview()
        } else {
            player.currentTime = 0
            player.play()
            previewing = true
        }
    }

    private func stopPreview() {
        if previewing { player?.stop() }
        previewing = false
    }
}

private final class PlayerDelegate: NSObject, AVAudioPlayerDelegate {
    var onFinish: (() -> Void)?
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.onFinish?() }
    }
}
