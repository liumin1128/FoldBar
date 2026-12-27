import Foundation
import ServiceManagement

@main
struct FoldingTests {
    @MainActor
    static func main() throws {
        var checks = 0
        func expect(_ value: Bool, _ reason: String, line: UInt = #line) {
            precondition(value, "Line \(line): \(reason)")
            checks += 1
        }

        func layout(_ positions: [CGFloat]) -> [CGRect] {
            positions.map { CGRect(x: $0, y: 1050, width: 16, height: 30) }
        }
        let old = layout([200, 180, 120, 100])
        expect(Boundary.savedSlot(old, previous: 1) == 1, "Keep the prior arrow identifier")
        expect(Boundary.savedSlot(old, previous: 2) == 0, "Preserve the rightmost anchor")
        expect(Boundary.savedSlot(old, previous: 0) == 2, "Preserve the other boundary")
        expect(Boundary.savedSlot(old, previous: -4) == 1, "Invalid saved index")
        expect(Boundary.savedSlot(layout([100, 100, 100, 100]), previous: 1) == nil, "Wait for distinct frames")
        expect(Boundary.savedSlot([], previous: 1) == nil, "Wait for layout")
        let screen = CGRect(x: 0, y: 0, width: 3440, height: 1348)
        let visible = CGRect(x: 0, y: 90, width: 3440, height: 1227)
        func cover(inset: CGFloat, height: CGFloat = 30, visibleFrame: CGRect = visible) -> CGRect? {
            Boundary.cover(screen: screen, visible: visibleFrame, rightArea: nil, height: height, inset: inset)
        }
        let area = cover(inset: 512)
        expect(area == CGRect(x: 1720, y: 1318, width: 1208, height: 30), "Stay in the menu bar")
        expect(area?.maxX == 2928, "Leave the entire arrow and pinned items alone")
        expect(cover(inset: 550)?.maxX == 2890, "Follow system changes on the right")
        expect(cover(inset: 0) == nil, "Do not cover an unidentified bar")
        expect(cover(inset: 1800) == nil, "Keep the left half clear on wide displays")
        expect(cover(inset: 512, height: 0) == nil, "No zero sized views")
        expect(cover(inset: 512, visibleFrame: screen) == nil, "No panel over an auto-hidden bar")
        expect(cover(inset: 512, height: 43) == nil, "Never extend into another app")

        func compactCover(width: CGFloat, origin: CGFloat = 0, inset: CGFloat = 465) -> CGRect? {
            let display = CGRect(x: origin, y: 0, width: width, height: 900)
            let work = CGRect(x: origin, y: 90, width: width, height: 779)
            return Boundary.cover(screen: display, visible: work, rightArea: nil, height: 30, inset: inset)
        }
        // A 1440 pt display with status items starting at x=512 and the divider at x=975.
        let compact = compactCover(width: 1440)
        expect(compact?.contains(CGRect(x: 512, y: 870, width: 463, height: 30)) == true,
               "Fold the entire group even when it crosses the screen midpoint")
        expect(compact?.maxX == 975, "Keep the arrow and pinned items visible on a compact display")
        expect(compactCover(width: 1440, inset: 240)?.minX == compact?.minX,
               "Moving the arrow right must not uncover the first icon")
        expect(compactCover(width: 1280, origin: -1280) == CGRect(x: -928, y: 870, width: 463, height: 30),
               "Measure the protected menu area from the secondary display's own origin")
        expect(compactCover(width: 1024, inset: 540)?.minX == 352,
               "Fold even when the arrow itself is left of center")
        expect(compactCover(width: 1024, inset: 672) == nil, "Stop before the application menu region")
        expect(compactCover(width: 640, inset: 300) == nil, "Do not shrink the menu reserve on tiny screens")
        expect(compactCover(width: 1920)?.minX == 960, "Preserve the midpoint on wide displays")

        let second = CGRect(x: -1440, y: -30, width: 1440, height: 900)
        let right = CGRect(x: -620, y: 833, width: 620, height: 37)
        let space = CGRect(x: -1440, y: -30, width: 1440, height: 863)
        let strip = Boundary.cover(screen: second, visible: space, rightArea: right, height: 30, inset: 310)
        expect(strip == CGRect(x: -620, y: 833, width: 310, height: 37), "Respect camera cutout and screen origin")
        expect(Boundary.cover(screen: second, visible: space, rightArea: right, height: 30,
                              inset: 630) == nil, "No overlap with the camera cutout")

        var immediate = HoverState()
        immediate.set(false)
        expect(immediate.update(at: 0, inside: true, busy: false, hover: Preferences().hover, delay: 0.75),
               "Default hover reveals on the very first tick")
        var state = HoverState()
        func transition(_ time: Double, inside: Bool, busy: Bool = false) -> Bool {
            state.update(at: time, inside: inside, busy: busy, hover: 0.15, delay: 0.75)
        }
        expect(!transition(0, inside: false), "Start departure delay")
        expect(!transition(0.7, inside: false), "Do not fold early")
        expect(!transition(0.8, inside: false, busy: true), "Leave a menu or drag alone")
        expect(!transition(1, inside: false), "Reset after tracking")
        expect(transition(1.75, inside: false) && !state.expanded, "Fold after departure")
        expect(!transition(2, inside: false), "Only fold once")
        expect(!transition(3, inside: true), "Wait on entry")
        expect(!transition(3.1, inside: false), "Cancel a short visit")
        expect(!transition(4, inside: true), "Restart on re-entry")
        expect(!transition(4.2, inside: true, busy: true), "Do not move a drop target mid-drag")
        expect(!transition(4.3, inside: true), "Reset dwell")
        expect(transition(4.5, inside: true) && state.expanded, "Reveal on hover")
        expect(!transition(5, inside: true), "Stay open while hovering")
        state.set(false, manual: true)
        expect(!transition(6, inside: true) && !transition(7, inside: true), "Click to close wins over hover")
        expect(!transition(8, inside: false), "Rearm when leaving")
        expect(!transition(9, inside: true) && transition(9.2, inside: true), "Next hover opens")
        expect(state.update(at: 10, inside: false, busy: false, hover: 0, delay: 0), "Immediate folding")
        expect(state.update(at: 11, inside: true, busy: false, hover: 0, delay: 0), "Immediate hover")

        let name = "local.foldbar.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        var prefs = Preferences.load(defaults)
        expect(prefs.shortcuts && prefs.hover == 0 && prefs.delay == 0.75, "Default behavior")
        let legacy = Data(#"{"rules":{"a":"folded","b":"tucked"},"shortcuts":false,"delay":0}"#.utf8)
        defaults.set(legacy, forKey: "settings.v2")
        prefs = Preferences.load(defaults)
        expect(!prefs.shortcuts && prefs.delay == 0.75, "Keep the shortcut preference only")
        prefs.hover = 0.25
        prefs.delay = 2
        prefs.shortcuts = true
        prefs.save(to: defaults)
        let saved = Preferences.load(defaults)
        expect(saved.hover == 0.25 && saved.delay == 2 && saved.shortcuts, "Reload timing choices")
        expect(defaults.data(forKey: "settings.v2") == legacy, "Preserve previous data")
        let data = defaults.data(forKey: "behavior.v3")!
        let payload = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        expect(Set(payload.keys) == ["shortcuts", "hover", "delay"], "No application lists")
        defaults.set(Data(), forKey: "behavior.v3")
        expect(Preferences.load(defaults).hover == 0, "Recover invalid preferences")

        do {
            let fake = FakeLoginItemService()
            let login = LaunchAtLogin(service: fake)
            expect(!login.isRegistered && !login.requiresApproval, "Login item starts off")
            expect(login.toggle() == .enabled && fake.registerCalls == 1 && fake.unregisterCalls == 0,
                   "Turn login item on")
            expect(login.isRegistered && !login.requiresApproval, "Reflect enabled login item")
            expect(login.toggle() == .disabled && fake.unregisterCalls == 1 && !login.isRegistered,
                   "Turn login item off")

            fake.status = .requiresApproval
            login.refresh()
            expect(login.isRegistered && login.requiresApproval, "Expose login item needing approval")
            login.openSystemSettings()
            expect(fake.openSettingsCalls == 1, "Open login-item settings")
            expect(login.toggle() == .disabled && fake.unregisterCalls == 2 && !login.isRegistered,
                   "Remove a pending login item")

            let pending = FakeLoginItemService()
            pending.resultAfterRegister = .requiresApproval
            let approval = LaunchAtLogin(service: pending)
            expect(approval.toggle() == .requiresApproval && approval.requiresApproval,
                   "Report approval required after registering")

            let firstLaunch = FakeLoginItemService(status: .notFound)
            let newlyInstalled = LaunchAtLogin(service: firstLaunch)
            expect(firstLaunch.status == .notFound && !newlyInstalled.isRegistered,
                   "Treat an unknown login item as off")
            expect(newlyInstalled.toggle() == .enabled && firstLaunch.registerCalls == 1,
                   "Register a newly installed app")

            let ignored = FakeLoginItemService(status: .notFound)
            ignored.resultAfterRegister = .notFound
            let noEffect = LaunchAtLogin(service: ignored)
            if case .failed(let message) = noEffect.toggle() {
                expect(!message.isEmpty && !noEffect.isRegistered, "Reject a registration with no status change")
            } else {
                expect(false, "Report a registration that did not change system state")
            }

            let rejecting = FakeLoginItemService()
            rejecting.registerError = NSError(domain: "FoldBarTests", code: 1,
                                               userInfo: [NSLocalizedDescriptionKey: "注册被拒绝"])
            let failed = LaunchAtLogin(service: rejecting)
            expect(failed.toggle() == .failed("注册被拒绝") && !failed.isRegistered,
                   "Preserve the actual registration error")

            let stuck = FakeLoginItemService(status: .enabled)
            stuck.unregisterError = NSError(domain: "FoldBarTests", code: 2,
                                             userInfo: [NSLocalizedDescriptionKey: "注销失败"])
            let enabled = LaunchAtLogin(service: stuck)
            expect(enabled.toggle() == .failed("注销失败") && enabled.isRegistered,
                   "Keep the enabled state when unregistering fails")
        }

        print("FoldBar: \(checks) checks passed")
    }
}

@MainActor
final class FakeLoginItemService: LoginItemService {
    var status: SMAppService.Status
    var resultAfterRegister: SMAppService.Status = .enabled
    var resultAfterUnregister: SMAppService.Status = .notRegistered
    var registerError: Error?
    var unregisterError: Error?
    private(set) var registerCalls = 0
    private(set) var unregisterCalls = 0
    private(set) var openSettingsCalls = 0

    init(status: SMAppService.Status = .notRegistered) {
        self.status = status
    }

    func register() throws {
        registerCalls += 1
        if let registerError { throw registerError }
        status = resultAfterRegister
    }

    func unregister() throws {
        unregisterCalls += 1
        if let unregisterError { throw unregisterError }
        status = resultAfterUnregister
    }

    func openSystemSettings() {
        openSettingsCalls += 1
    }
}
