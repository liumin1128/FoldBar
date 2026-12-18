import AppKit
import QuartzCore

/// Keep the real icons in place. The compositor extends the empty edge
/// of the menu bar over them without transferring screen pixels to the app.
@MainActor
final class BarCover: NSPanel {
    private let backdrop: CALayer

    init?(rect: CGRect) {
        // These compositing types are not public API. Decline to cover any
        // content if the expected displacement filter is unavailable.
        let selector = NSSelectorFromString("filterWithType:")
        guard let layerType = NSClassFromString("CABackdropLayer") as? CALayer.Type,
              layerType.instancesRespond(to: NSSelectorFromString("setWindowServerAware:")),
              let factory = NSClassFromString("CAFilter") as? NSObject.Type, factory.responds(to: selector),
              let filter = factory.perform(selector, with: "displacementMap")?.takeUnretainedValue() as? NSObject,
              let keys = filter.value(forKey: "inputKeys") as? [String],
              Set(["inputMaskImage", "inputOffset", "inputAmount"]).isSubset(of: keys),
              let context = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard let mask = context.makeImage() else { return nil }
        filter.setValue(mask, forKey: "inputMaskImage")
        filter.setValue(NSValue(point: CGPoint(x: 0, y: rect.height * 2)), forKey: "inputOffset")
        filter.setValue(1, forKey: "inputAmount")
        backdrop = layerType.init()
        backdrop.setValue(true, forKey: "windowServerAware")
        backdrop.filters = [filter]

        super.init(contentRect: rect, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        animationBehavior = .none
        hasShadow = false
        hidesOnDeactivate = false
        ignoresMouseEvents = true
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        let host = NSView(frame: CGRect(origin: .zero, size: rect.size))
        host.wantsLayer = true
        host.layer?.addSublayer(backdrop)
        contentView = host
    }

    func present(rect: CGRect) {
        if !isVisible || frame != rect {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            setFrame(rect, display: false)
            backdrop.frame = CGRect(origin: .zero, size: rect.size)
            CATransaction.commit()
            if !isVisible { orderFrontRegardless() }
        }
    }
}
