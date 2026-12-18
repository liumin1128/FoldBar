import AppKit

@MainActor
final class BarDivider {
    private static let anchorKey = "arrowSlot"
    private let bar = NSStatusBar.system
    private let defaults = UserDefaults.standard
    private var item: NSStatusItem?
    private var oldItems: [NSStatusItem] = []
    private var sample: [CGRect] = []
    private let started = ProcessInfo.processInfo.systemUptime
    private var covers: [NSScreen: BarCover] = [:]
    private var folded = false
    private weak var target: AnyObject?
    private let action: Selector
    private(set) var warning: String?

    init(target: AnyObject, action: Selector) {
        self.target = target
        self.action = action
        let saved = defaults.object(forKey: Self.anchorKey) as? Int
        let upgrading = ["settings.v2", "behavior.v3", "dividerPosition"].contains {
            defaults.object(forKey: $0) != nil
        }
        if saved == nil && upgrading {
            // On the first launch recover which of the four previous status
            // items owned the arrow. The system remembers positions by name.
            oldItems = (0..<4).map { makeItem($0, length: 0) }
        } else {
            let slot = saved.flatMap { (0..<4).contains($0) ? $0 : nil } ?? 1
            defaults.set(slot, forKey: Self.anchorKey)
            use(makeItem(slot, length: 16))
        }
    }

    private func makeItem(_ index: Int, length: CGFloat) -> NSStatusItem {
        let item = bar.statusItem(withLength: length)
        item.autosaveName = "FoldBar.Edge.\(index)"
        item.isVisible = true
        return item
    }

    private func use(_ anchor: NSStatusItem) {
        item = anchor
        guard let button = anchor.button else { return }
        button.target = target
        button.action = action
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        render()
    }

    func prepare() {
        guard item == nil, oldItems.count == 4 else { return }
        let frames = oldItems.map { $0.button?.window?.frame ?? .zero }
        // On launch AppKit briefly reports the same frame for every item.
        let index = defaults.object(forKey: "dividerPosition") as? Int ?? 1
        let settled = frames == sample ? Boundary.savedSlot(frames, previous: index) : nil
        sample = frames
        // On a crowded bar an overflowed legacy item may never get a frame.
        guard settled != nil || ProcessInfo.processInfo.systemUptime - started > 2 else { return }
        let slot = settled ?? 1
        let anchor = oldItems[slot]
        for other in oldItems where other !== anchor { bar.removeStatusItem(other) }
        oldItems.removeAll()
        defaults.set(slot, forKey: Self.anchorKey)
        anchor.length = 16
        use(anchor)
    }

    var height: CGFloat {
        max(bar.thickness, item?.button?.window?.frame.height ?? 0)
    }

    func remove() {
        clearCovers()
        for old in oldItems { bar.removeStatusItem(old) }
        if let item { bar.removeStatusItem(item) }
    }

    private func render() {
        guard let button = item?.button else { return }
        button.setAccessibilityLabel(folded ? "FoldBar · 已收起" : "FoldBar · 已展开")
        let direction: CGFloat = folded ? -1 : 1
        let image = NSImage(size: NSSize(width: 14, height: 14), flipped: false) { _ in
            let path = NSBezierPath()
            path.move(to: NSPoint(x: 7 - 2.5 * direction, y: 2))
            path.line(to: NSPoint(x: 7 + 2.5 * direction, y: 7))
            path.line(to: NSPoint(x: 7 - 2.5 * direction, y: 12))
            path.lineWidth = 1.5
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            NSColor.black.setStroke()
            path.stroke()
            return true
        }
        image.isTemplate = true
        button.image = image
    }

    private func clearCovers() {
        for cover in covers.values { cover.orderOut(nil) }
    }

    func expanded() {
        clearCovers()
        guard folded else { return }
        folded = false
        render()
    }

    func collapse() -> Bool {
        guard item != nil else { return false }
        folded = true
        refresh()
        if folded { render() }
        return folded
    }

    func refresh() {
        guard folded else { return }
        let screens = NSScreen.screens
        let options = NSApp.currentSystemPresentationOptions
        guard let window = item?.button?.window, window.isVisible,
              let source = screens.first(where: { $0.frame.contains(CGPoint(x: window.frame.midX, y: window.frame.midY)) }),
              NSMenu.menuBarVisible(), !options.contains(.hideMenuBar), !options.contains(.autoHideMenuBar)
        else { clearCovers(); return }
        let inset = source.frame.maxX - window.frame.minX
        for screen in covers.keys where !screens.contains(screen) {
            covers.removeValue(forKey: screen)?.orderOut(nil)
        }
        for screen in screens {
            guard let rect = Boundary.cover(screen: screen.frame, visible: screen.visibleFrame,
                    rightArea: screen.auxiliaryTopRightArea, height: height, inset: inset) else {
                covers[screen]?.orderOut(nil)
                continue
            }
            guard let cover = covers[screen] ?? BarCover(rect: rect) else {
                warning = "当前系统不支持原位收起，图标保持可见"
                expanded()
                return
            }
            covers[screen] = cover
            cover.present(rect: rect)
        }
    }
}
