import Foundation
import UserNotifications

final class NotificationService: NSObject, ObservableObject {
    static let shared = NotificationService()

    override private init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .badge, .sound]
        ) { granted, error in
            if let error { print("[Notifications] Error: \(error)") }
        }
    }

    // Called immediately when a breach is detected
    func sendBreachAlert(habit: Habit, amount: Double, orgName: String) {
        let content = UNMutableNotificationContent()
        content.title = "⚠️ Habit Broken: \(habit.type.displayName)"
        content.body = "$\(String(format: "%.2f", amount)) is being donated to \(orgName). Stay strong!"
        content.sound = .defaultCritical
        content.badge = 1
        content.userInfo = ["habitID": habit.id, "amount": amount, "orgName": orgName]

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "breach-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    // Daily check-in / streak notification
    func sendStreakNotification(days: Int) {
        let content = UNMutableNotificationContent()
        content.title = "🔥 \(days)-Day Streak!"
        content.body = "You haven't broken any habits in \(days) days. Keep it up!"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "streak-\(days)",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    // Bedtime warning (15 min before late-night cutoff)
    func scheduleBedtimeWarning(bedtime: Date) {
        let content = UNMutableNotificationContent()
        content.title = "🌙 Bedtime Approaching"
        content.body = "Put your phone down in 15 minutes or face the consequences."
        content.sound = .default

        var calendar = Calendar.current
        let bedtimeComponents = calendar.dateComponents([.hour, .minute], from: bedtime)
        var warningComponents = bedtimeComponents
        warningComponents.minute = (warningComponents.minute ?? 0) - 15
        if (warningComponents.minute ?? 0) < 0 {
            warningComponents.minute = (warningComponents.minute ?? 0) + 60
            warningComponents.hour = (warningComponents.hour ?? 0) - 1
        }

        let trigger = UNCalendarNotificationTrigger(dateMatching: warningComponents, repeats: true)
        let request = UNNotificationRequest(
            identifier: "bedtime-warning",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    // Social media limit warning (80% of daily limit used)
    func sendSocialMediaWarning(minutesLeft: Int) {
        let content = UNMutableNotificationContent()
        content.title = "📱 Social Media Warning"
        content.body = "Only \(minutesLeft) minutes left before you're charged. Put it down!"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "social-warning",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    func clearBadge() {
        UNUserNotificationCenter.current().setBadgeCount(0) { _ in }
    }
}

extension NotificationService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        completionHandler()
    }
}
