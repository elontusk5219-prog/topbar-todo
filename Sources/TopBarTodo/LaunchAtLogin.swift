import Foundation
import ServiceManagement

/// 封装登录项开关。注册/反注册失败时回读真实状态,保证开关与系统实际一致。
final class LaunchAtLogin: ObservableObject {
    @Published var isEnabled: Bool

    init() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // 忽略错误,下面统一回读真实状态
        }
        isEnabled = SMAppService.mainApp.status == .enabled
    }
}
