import UIKit

final class PowerManager {
    static let shared = PowerManager()

    private let preferenceKey = "keepScreenAwake"
    private init() {}

    var keepScreenAwake: Bool {
        get {
            guard UserDefaults.standard.object(forKey: preferenceKey) != nil else {
                return true
            }
            return UserDefaults.standard.bool(forKey: preferenceKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: preferenceKey)
            applyForegroundPreference()
        }
    }

    func applyForegroundPreference() {
        UIApplication.shared.isIdleTimerDisabled = keepScreenAwake
    }

    func restoreSystemIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = false
    }
}
