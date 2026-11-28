import AppKit

// Developer aid: `TouchTrap --iconset <dir>` writes the app icon images and exits.
if let flag = CommandLine.arguments.firstIndex(of: "--iconset"), CommandLine.arguments.count > flag + 1 {
    TrapIcon.writeIconSet(to: CommandLine.arguments[flag + 1])
    exit(0)
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) { app.run() }
}
