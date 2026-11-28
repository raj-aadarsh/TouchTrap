import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private let trap = Trap()
    private var signalSources: [DispatchSourceSignal] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Only ever start when the user opens it: never reopen after a restart or login.
        NSApp.disableRelaunchOnLogin()
        // If TouchTrap was force-quit or crashed while armed last time,
        // put the motion sensor back the way it was before anything else.
        MotionSensor.restoreOriginal()
        // Being asked to quit from outside (Activity Monitor, `kill`, logout)
        // also restores everything before exiting.
        for sig in [SIGTERM, SIGINT, SIGHUP] {
            signal(sig, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            source.setEventHandler { [weak self] in
                MainActor.assumeIsolated { self?.trap.stop() }
                exit(0)
            }
            source.resume()
            signalSources.append(source)
        }

        let host = NSHostingController(rootView: MenuView(trap: trap, onQuit: { NSApp.terminate(nil) }))
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.behavior = .transient
        popover.animates = true

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(togglePopover(_:))
        statusItem = item
        trap.onStateChange = { [weak self] state in self?.updateIcon(state) }
        updateIcon(trap.state)
    }

    func applicationWillTerminate(_ notification: Notification) {
        trap.stop()
    }

    /// The menu bar icon shows at a glance whether the trap is on.
    private func updateIcon(_ state: Trap.State) {
        let image: NSImage
        switch state {
        case .off: image = MenuBarIcon.image(color: nil, waves: false)
        case .arming: image = MenuBarIcon.image(color: .systemOrange, waves: false)
        case .armed: image = MenuBarIcon.image(color: .systemRed, waves: false)
        case .ringing: image = MenuBarIcon.image(color: .systemRed, waves: true)
        }
        statusItem?.length = image.size.width + 8
        statusItem?.button?.image = image
    }

    @objc private func togglePopover(_ sender: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(sender)
        } else {
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
