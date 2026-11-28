import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private let trap = Trap()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let host = NSHostingController(rootView: MenuView(trap: trap, onQuit: { NSApp.terminate(nil) }))
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.behavior = .transient
        popover.animates = true

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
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
        let name: String
        var color: NSColor?
        switch state {
        case .off: name = "hand.raised"
        case .arming: name = "timer"; color = .systemOrange
        case .armed: name = "hand.raised.fill"; color = .systemRed
        case .ringing: name = "speaker.wave.3.fill"; color = .systemRed
        }
        var image = NSImage(systemSymbolName: name, accessibilityDescription: "TouchTrap")
        if let color {
            image = image?.withSymbolConfiguration(.init(paletteColors: [color]))
            image?.isTemplate = false
        } else {
            image?.isTemplate = true
        }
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
