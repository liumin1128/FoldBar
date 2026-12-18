import AppKit

@MainActor
final class Interactions {
    private let divider: BarDivider
    private var state = HoverState()
    private var timer: Timer?
    private var settleUntil = 0.0
    private var refreshAt = 0.0
    private var checkMenuAt = 0.0
    private var menuTracking = false
    var preferences = Preferences.load(.standard)
    var paused = false
    var expanded: Bool { state.expanded }
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    init(divider: BarDivider) { self.divider = divider }

    func start() {
        settleUntil = now + 0.75
        let tick = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        tick.tolerance = 0.005
        timer = tick
        RunLoop.main.add(tick, forMode: .common)
    }

    func stop() { timer?.invalidate() }

    func reveal() {
        state.set(true)
        divider.expanded()
    }

    func toggle() {
        if state.expanded {
            state.set(false, manual: true)
            collapse()
        } else { reveal() }
    }

    private func collapse() {
        if !divider.collapse() {
            state.set(true)
            settleUntil = now + 0.15
        }
    }

    private func tick() {
        let time = now
        guard !paused else { return }
        let pressed = NSEvent.pressedMouseButtons != 0
        if time >= settleUntil { divider.prepare() }
        let barHeight = divider.height
        let point = NSEvent.mouseLocation
        let inside = NSScreen.screens.contains { screen in
            let frame = screen.frame
            let height = max(screen.safeAreaInsets.top, barHeight)
            return point.x >= frame.minX && point.x < frame.maxX &&
                point.y <= frame.maxY && point.y >= frame.maxY - height - 1
        }
        if !state.expanded && !inside && time >= refreshAt {
            divider.refresh()
            refreshAt = time + 0.15
        }
        if state.expanded && !inside && time >= checkMenuAt {
            menuTracking = Self.hasOpenMenu()
            checkMenuAt = time + 0.25
        }
        let busy = pressed || (state.expanded && time < settleUntil) || (state.expanded && !inside && menuTracking)
        if state.update(at: time, inside: inside, busy: busy, hover: preferences.hover, delay: preferences.delay) {
            if state.expanded { reveal() } else { collapse() }
        }
    }

    // Read window layers only. No screen capture or global keyboard monitor.
    private static func hasOpenMenu() -> Bool {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                 kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains {
            ($0[kCGWindowLayer as String] as? Int) == Int(CGWindowLevelForKey(.popUpMenuWindow))
        }
    }
}
