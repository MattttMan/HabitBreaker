import Foundation
import DeviceActivity
import ManagedSettings

// MARK: - Device Activity Monitor Extension
// This extension runs out-of-process when a DeviceActivityEvent threshold is hit.
// It writes a PendingBreach to the shared App Group, which the main app picks up.
// The main app handles payment + notifications when it becomes active.

class HabitBreakerActivityMonitor: DeviceActivityMonitor {

    private let store = ManagedSettingsStore()

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        // Monitoring interval started — nothing needed here
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)

        // Late-night screen time: interval ended means the morning came
        // and they were using their phone during the restricted window
        if activity.rawValue.hasPrefix("late_night_") {
            let habitID = activity.rawValue.replacingOccurrences(of: "late_night_", with: "")
            reportBreach(habitID: habitID, habitType: .lateNightScreen)
        }
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)

        let raw = activity.rawValue

        if raw.hasPrefix("social_media_") {
            let habitID = raw.replacingOccurrences(of: "social_media_", with: "")
            reportBreach(habitID: habitID, habitType: .socialMedia)

        } else if raw.hasPrefix("pornography_") {
            let habitID = raw.replacingOccurrences(of: "pornography_", with: "")
            reportBreach(habitID: habitID, habitType: .pornography)

        } else if raw.hasPrefix("impulse_spending_") {
            let habitID = raw.replacingOccurrences(of: "impulse_spending_", with: "")
            reportBreach(habitID: habitID, habitType: .impulseSpending)
        }
    }

    override func intervalWillStartWarning(for activity: DeviceActivityName) {
        super.intervalWillStartWarning(for: activity)
        // Optional: warn before a new monitoring interval begins
    }

    override func eventWillReachThresholdWarning(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventWillReachThresholdWarning(event, activity: activity)

        // Write a warning event to the app group so the main app can show a notification
        let raw = activity.rawValue
        if raw.hasPrefix("social_media_") {
            writePendingWarning(type: "social_media_warning")
        }
    }

    // MARK: - Private

    private func reportBreach(habitID: String, habitType: HabitType) {
        let pending = PendingBreach(
            habitID: habitID,
            habitType: habitType,
            detectedAt: Date()
        )

        guard let data = try? JSONEncoder().encode(pending) else { return }

        // Write to shared App Group storage for the main app to pick up
        let defaults = UserDefaults(suiteName: "group.com.habitbreaker.app")
        defaults?.set(data, forKey: "pendingBreach")
        defaults?.synchronize()

        print("[Monitor] Breach reported: \(habitType.rawValue) for habit: \(habitID)")
    }

    private func writePendingWarning(type: String) {
        let defaults = UserDefaults(suiteName: "group.com.habitbreaker.app")
        defaults?.set(type, forKey: "pendingWarning")
        defaults?.synchronize()
    }
}

// MARK: - Shared Types (duplicated from main app for extension isolation)
// The extension cannot import the main app target, so these are redefined here.

enum HabitType: String, Codable {
    case drivingAndTexting = "driving_texting"
    case pornography = "pornography"
    case socialMedia = "social_media"
    case lateNightScreen = "late_night_screen"
    case impulseSpending = "impulse_spending"
}

struct PendingBreach: Codable {
    let habitID: String
    let habitType: HabitType
    let detectedAt: Date
}
