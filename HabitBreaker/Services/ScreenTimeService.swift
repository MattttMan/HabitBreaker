import Foundation
import FamilyControls
import DeviceActivity
import ManagedSettings
import CoreMotion
import CoreLocation

// MARK: - Screen Time Service
// Manages Family Controls authorization and sets up DeviceActivity monitoring.
// The actual breach detection happens in the HabitBreakerMonitor extension.

@MainActor
final class ScreenTimeService: NSObject, ObservableObject {
    static let shared = ScreenTimeService()

    @Published var authorizationStatus: AuthorizationStatus = .notDetermined
    @Published var isMonitoring = false

    private let activityCenter = DeviceActivityCenter()
    private let store = ManagedSettingsStore()
    private let motionManager = CMMotionActivityManager()
    private let locationManager = CLLocationManager()

    private var isInVehicle = false
    private var currentSpeed: Double = 0.0

    enum AuthorizationStatus {
        case notDetermined
        case authorized
        case denied
    }

    private override init() {
        super.init()
        locationManager.delegate = self
    }

    // MARK: - Authorization

    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            authorizationStatus = .authorized
            print("[ScreenTime] Authorization granted")
        } catch {
            authorizationStatus = .denied
            print("[ScreenTime] Authorization denied: \(error)")
        }
    }

    // MARK: - Start Monitoring for All Active Habits

    func startMonitoring(habits: [Habit]) {
        guard authorizationStatus == .authorized else { return }

        for habit in habits where habit.isActive {
            switch habit.type {
            case .socialMedia:
                startSocialMediaMonitoring(habit: habit)
            case .lateNightScreen:
                startLateNightMonitoring(habit: habit)
            case .pornography:
                startPornographyMonitoring(habit: habit)
            case .impulseSpending:
                startImpulseSpendingMonitoring(habit: habit)
            case .drivingAndTexting:
                startDrivingMonitoring(habit: habit)
            }
        }

        isMonitoring = true
    }

    func stopMonitoring() {
        activityCenter.stopMonitoring()
        motionManager.stopActivityUpdates()
        locationManager.stopUpdatingLocation()
        isMonitoring = false
        print("[ScreenTime] Stopped all monitoring")
    }

    // MARK: - Social Media Monitoring

    private func startSocialMediaMonitoring(habit: Habit) {
        let limitSeconds = Double(habit.dailyLimitMinutes * 60)

        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true
        )

        // Decode stored FamilyActivitySelection if available, otherwise use default
        var selection = FamilyActivitySelection()
        if let data = habit.screenTimeSelectionData {
            selection = (try? PropertyListDecoder().decode(FamilyActivitySelection.self, from: data)) ?? selection
        }

        let event = DeviceActivityEvent(
            applications: selection.applicationTokens,
            categories: selection.categoryTokens,
            webDomains: selection.webDomainTokens,
            threshold: DateComponents(second: Int(limitSeconds))
        )

        do {
            try activityCenter.startMonitoring(
                .socialMedia(habitID: habit.id),
                during: schedule,
                events: [DeviceActivityEvent.Name("threshold"): event]
            )
            print("[ScreenTime] Started social media monitoring for habit: \(habit.id)")
        } catch {
            print("[ScreenTime] Failed to start social media monitoring: \(error)")
        }
    }

    // MARK: - Late Night Screen Monitoring

    private func startLateNightMonitoring(habit: Habit) {
        let cal = Calendar.current
        let bedtimeComponents = cal.dateComponents([.hour, .minute], from: habit.bedtime)
        let wakeComponents = DateComponents(hour: 6, minute: 0)

        let schedule = DeviceActivitySchedule(
            intervalStart: bedtimeComponents,
            intervalEnd: wakeComponents,
            repeats: true
        )

        // Any screen use during the late-night window triggers after 5 minutes
        let event = DeviceActivityEvent(
            threshold: DateComponents(minute: 5)
        )

        do {
            try activityCenter.startMonitoring(
                .lateNight(habitID: habit.id),
                during: schedule,
                events: [DeviceActivityEvent.Name("threshold"): event]
            )
            print("[ScreenTime] Started late-night monitoring for habit: \(habit.id)")
        } catch {
            print("[ScreenTime] Failed to start late-night monitoring: \(error)")
        }
    }

    // MARK: - Pornography Monitoring

    private func startPornographyMonitoring(habit: Habit) {
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true
        )

        // Block adult content categories via ManagedSettings
        store.webContent.blockedByFilter = .auto(except: [])

        let event = DeviceActivityEvent(
            // Adult content category
            threshold: DateComponents(second: 10)
        )

        do {
            try activityCenter.startMonitoring(
                .pornography(habitID: habit.id),
                during: schedule,
                events: [DeviceActivityEvent.Name("threshold"): event]
            )
            print("[ScreenTime] Started pornography monitoring for habit: \(habit.id)")
        } catch {
            print("[ScreenTime] Failed to start pornography monitoring: \(error)")
        }
    }

    // MARK: - Impulse Spending Monitoring

    private func startImpulseSpendingMonitoring(habit: Habit) {
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true
        )

        var selection = FamilyActivitySelection()
        if let data = habit.screenTimeSelectionData {
            selection = (try? PropertyListDecoder().decode(FamilyActivitySelection.self, from: data)) ?? selection
        }

        let event = DeviceActivityEvent(
            applications: selection.applicationTokens,
            threshold: DateComponents(minute: 2) // 2 min in shopping app = impulse risk
        )

        do {
            try activityCenter.startMonitoring(
                .impulseSpending(habitID: habit.id),
                during: schedule,
                events: [DeviceActivityEvent.Name("threshold"): event]
            )
            print("[ScreenTime] Started impulse spending monitoring for habit: \(habit.id)")
        } catch {
            print("[ScreenTime] Failed to start impulse spending monitoring: \(error)")
        }
    }

    // MARK: - Driving & Texting Monitoring

    private func startDrivingMonitoring(habit: Habit) {
        // Use CoreMotion to detect automotive motion + CoreLocation for speed
        locationManager.requestAlwaysAuthorization()
        locationManager.startUpdatingLocation()
        locationManager.activityType = .automotiveNavigation
        locationManager.distanceFilter = 10

        if CMMotionActivityManager.isActivityAvailable() {
            motionManager.startActivityUpdates(to: .main) { [weak self] activity in
                guard let activity else { return }
                self?.isInVehicle = activity.automotive
            }
        }
    }

    // Called when screen turns on while in a moving vehicle
    // This is checked in the breach handler
    var isDrivingAndUsingPhone: Bool {
        return isInVehicle && currentSpeed > 15 // > 15 mph
    }
}

// MARK: - CLLocationManagerDelegate

extension ScreenTimeService: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        let speed = location.speed >= 0 ? location.speed * 2.237 : 0 // Convert m/s to mph
        Task { @MainActor in
            self.currentSpeed = speed
        }
    }
}

// MARK: - DeviceActivityName Extensions

extension DeviceActivityName {
    static func socialMedia(habitID: String) -> DeviceActivityName {
        DeviceActivityName("social_media_\(habitID)")
    }

    static func lateNight(habitID: String) -> DeviceActivityName {
        DeviceActivityName("late_night_\(habitID)")
    }

    static func pornography(habitID: String) -> DeviceActivityName {
        DeviceActivityName("pornography_\(habitID)")
    }

    static func impulseSpending(habitID: String) -> DeviceActivityName {
        DeviceActivityName("impulse_spending_\(habitID)")
    }
}
