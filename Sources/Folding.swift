import CoreGraphics
import Foundation

enum Boundary {
    static func savedSlot(_ frames: [CGRect], previous: Int) -> Int? {
        guard frames.count == 4, frames.allSatisfy({ $0.width > 0 && $0.width < 80 }),
              Set(frames.map(\.minX)).count == frames.count else { return nil }
        let pair = (0...2).contains(previous) ? previous : 1
        return frames.indices.sorted { frames[$0].minX < frames[$1].minX }[pair + 1]
    }

    static func cover(screen: CGRect, visible: CGRect, rightArea: CGRect?,
                      height: CGFloat, inset: CGFloat) -> CGRect? {
        let reserved = screen.maxY - visible.maxY
        guard height > 0, reserved >= height - 1, inset > 0 else { return nil }
        let left = rightArea?.minX ?? screen.midX
        let right = screen.maxX - inset
        let barHeight = max(height, rightArea?.height ?? 0)
        guard right > left, reserved >= barHeight - 1 else { return nil }
        return CGRect(x: left, y: screen.maxY - barHeight, width: right - left, height: barHeight)
    }
}

struct HoverState {
    private(set) var expanded = true
    private var since: TimeInterval?
    private var waitForExit = false

    mutating func set(_ value: Bool, manual: Bool = false) {
        expanded = value
        since = nil
        waitForExit = manual && !value
    }

    // True only on a transition. Never change widths during a system drag.
    mutating func update(at now: TimeInterval, inside: Bool, busy: Bool,
                         hover: Double, delay: Double) -> Bool {
        if !inside { waitForExit = false }
        guard !busy, !waitForExit, inside != expanded else {
            since = nil
            return false
        }
        let interval = inside ? hover : delay
        if since == nil { since = now }
        guard now - (since ?? now) >= interval else { return false }
        set(inside)
        return true
    }
}

struct Preferences: Codable {
    var hover: Double = 0
    var delay: Double = 0.75
    var shortcuts = true

    static func load(_ defaults: UserDefaults) -> Preferences {
        if let data = defaults.data(forKey: "behavior.v3"),
           let current = try? JSONDecoder().decode(Self.self, from: data) { return current }
        // Per-app lists from the old editor must never override actual positions.
        struct Previous: Decodable { let shortcuts: Bool }
        var settings = Self()
        if let data = defaults.data(forKey: "settings.v2"),
           let old = try? JSONDecoder().decode(Previous.self, from: data) {
            settings.shortcuts = old.shortcuts
        }
        return settings
    }

    func save(to defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(self), forKey: "behavior.v3")
    }
}
