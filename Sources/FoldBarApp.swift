import AppKit

@main
@MainActor
final class FoldBarApp: NSObject, NSApplicationDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = FoldBarApp()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }

    private lazy var divider = BarDivider(target: self, action: #selector(click))
    private lazy var interactions = Interactions(divider: divider)
    private lazy var shortcut = ToggleShortcut { [weak self] in self?.toggle() }
    private lazy var launchAtLogin = LaunchAtLogin()
    private var shortcutUnavailable = false
    private var started = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let id = Bundle.main.bundleIdentifier else { return }
        let other = NSRunningApplication.runningApplications(withBundleIdentifier: id)
            .first { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated }
        if let other, other.bundleURL?.path == "/Applications/FoldBar.app" || other.bundleURL == Bundle.main.bundleURL { NSApp.terminate(nil); return }
        let installed = URL(fileURLWithPath: "/Applications/FoldBar.app")
        if Bundle.main.bundleURL.path != installed.path, let copy = Bundle(url: installed),
           copy.bundleIdentifier == id, let target = copy.executableURL, let source = Bundle.main.executableURL,
           FileManager.default.contentsEqual(atPath: source.path, andPath: target.path) {
            let config = NSWorkspace.OpenConfiguration()
            config.createsNewApplicationInstance = true
            NSWorkspace.shared.openApplication(at: installed, configuration: config) { [weak self] _, error in
                DispatchQueue.main.async {
                    if error == nil { NSApp.terminate(nil) }
                    else { self?.begin() }
                }
            }
            return
        }
        begin()
    }

    private func begin() {
        started = true
        configureKeys()
        interactions.start()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if started { interactions.reveal() }
        return true
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        if started { interactions.reveal() }
    }

    func applicationWillTerminate(_ notification: Notification) {
        guard started else { return }
        interactions.stop()
        shortcut.stop()
        divider.remove()
    }

    @objc private func click() {
        let event = NSApp.currentEvent
        let flags = (event?.modifierFlags ?? []).union(NSEvent.modifierFlags)
        guard !flags.contains(.command) else { return }
        if event?.type == .rightMouseUp || flags.contains(.control) { contextMenu() }
        else { toggle() }
    }

    @objc private func toggle() {
        interactions.toggle()
    }

    private func contextMenu() {
        interactions.paused = true
        let menu = NSMenu()
        menu.autoenablesItems = false
        @discardableResult
        func add(_ label: String, _ action: Selector?) -> NSMenuItem {
            let entry = menu.addItem(withTitle: label, action: action, keyEquivalent: "")
            entry.target = self
            entry.isEnabled = action != nil
            return entry
        }
        add("⌘ 拖动图标　左侧收起 · 右侧常驻", nil)
        if let warning = divider.warning { add(warning, nil) }
        menu.addItem(.separator())
        add(interactions.expanded ? "收起左侧图标" : "展开左侧图标", #selector(toggle))
        menu.addItem(.separator())
        func options(_ label: String, current: Double, values: [Double], action: Selector) {
            let parent = add(label, nil)
            parent.isEnabled = true
            let submenu = NSMenu()
            parent.submenu = submenu
            for seconds in values {
                let item = submenu.addItem(withTitle: seconds == 0 ? "立即" : "\(seconds) 秒",
                                           action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = seconds
                item.state = current == seconds ? .on : .off
            }
        }
        options("悬停展开延迟", current: interactions.preferences.hover,
                values: [0, 0.15, 0.25, 0.5], action: #selector(changeHover))
        options("移开收起延迟", current: interactions.preferences.delay,
                values: [0, 0.5, 0.75, 1, 2, 3, 5], action: #selector(changeDelay))
        launchAtLogin.refresh()
        let startup = add("登录时自动启动", #selector(toggleLaunchAtLogin))
        startup.state = launchAtLogin.isRegistered ? .on : .off
        if launchAtLogin.requiresApproval {
            add("需要批准 · 打开登录项设置…", #selector(openLoginItemsSettings))
        }
        add("切换快捷键　⌥⌘,", #selector(changeKeys)).state = interactions.preferences.shortcuts ? .on : .off
        if shortcutUnavailable { add("⌥⌘, 已被占用", nil) }
        menu.addItem(.separator())
        add("退出 FoldBar", #selector(quit))
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
        interactions.paused = false
    }

    @objc private func changeHover(_ sender: NSMenuItem) {
        guard let delay = sender.representedObject as? Double else { return }
        interactions.preferences.hover = delay
        interactions.preferences.save()
    }

    @objc private func changeDelay(_ sender: NSMenuItem) {
        guard let delay = sender.representedObject as? Double else { return }
        interactions.preferences.delay = delay
        interactions.preferences.save()
    }

    @objc private func changeKeys() {
        interactions.preferences.shortcuts.toggle()
        interactions.preferences.save()
        configureKeys()
    }

    @objc private func toggleLaunchAtLogin() {
        switch launchAtLogin.toggle() {
        case .enabled, .disabled:
            break
        case .requiresApproval:
            NSApp.activate()
            let alert = NSAlert()
            alert.messageText = "需要允许登录项"
            alert.informativeText = "FoldBar 已加入登录项，但尚未获准在登录时启动。请在“系统设置 → 通用 → 登录项与扩展”中允许 FoldBar。"
            alert.addButton(withTitle: "打开登录项设置")
            alert.addButton(withTitle: "稍后")
            if alert.runModal() == .alertFirstButtonReturn {
                launchAtLogin.openSystemSettings()
            }
        case .failed(let message):
            NSApp.activate()
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "无法更新登录时自动启动"
            alert.informativeText = message
            alert.addButton(withTitle: "好")
            alert.runModal()
        }
    }

    @objc private func openLoginItemsSettings() {
        launchAtLogin.openSystemSettings()
    }

    private func configureKeys() {
        shortcut.stop()
        shortcutUnavailable = interactions.preferences.shortcuts && !shortcut.start()
    }

    @objc private func quit() { NSApp.terminate(nil) }
}
