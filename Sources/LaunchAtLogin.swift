import Foundation
import ServiceManagement

enum LaunchAtLoginOutcome: Equatable {
    case enabled
    case disabled
    case requiresApproval
    case failed(String)
}

@MainActor
protocol LoginItemService {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
    func openSystemSettings()
}

@MainActor
struct SystemLoginItemService: LoginItemService {
    var status: SMAppService.Status { SMAppService.mainApp.status }

    func register() throws { try SMAppService.mainApp.register() }
    func unregister() throws { try SMAppService.mainApp.unregister() }
    func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}

@MainActor
final class LaunchAtLogin {
    private let service: any LoginItemService
    private(set) var status: SMAppService.Status

    init(service: any LoginItemService) {
        self.service = service
        status = service.status
    }

    convenience init() {
        self.init(service: SystemLoginItemService())
    }

    /// A registered but user-disabled login item is still registered so the
    /// menu can guide the user back to System Settings.
    var isRegistered: Bool {
        status == .enabled || status == .requiresApproval
    }

    var requiresApproval: Bool {
        status == .requiresApproval
    }

    func refresh() {
        status = service.status
    }

    @discardableResult
    func toggle() -> LaunchAtLoginOutcome {
        refresh()
        let removing = isRegistered
        do {
            if removing { try service.unregister() }
            else { try service.register() }
        } catch {
            refresh()
            return .failed(error.localizedDescription)
        }
        refresh()
        if removing { return .disabled }
        switch status {
        case .enabled: return .enabled
        case .requiresApproval: return .requiresApproval
        default: return .failed("系统未接受登录项注册。")
        }
    }

    func openSystemSettings() {
        service.openSystemSettings()
    }
}
