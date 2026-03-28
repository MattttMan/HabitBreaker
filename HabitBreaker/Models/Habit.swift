import Foundation
import FamilyControls

// MARK: - Habit Type

enum HabitType: String, CaseIterable, Codable, Identifiable {
    case drivingAndTexting = "driving_texting"
    case pornography = "pornography"
    case socialMedia = "social_media"
    case lateNightScreen = "late_night_screen"
    case impulseSpending = "impulse_spending"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .drivingAndTexting: return "Driving & Texting"
        case .pornography: return "Pornography"
        case .socialMedia: return "Excessive Social Media"
        case .lateNightScreen: return "Late-Night Screen Time"
        case .impulseSpending: return "Impulse Spending"
        }
    }

    var description: String {
        switch self {
        case .drivingAndTexting: return "Phone usage detected while vehicle is moving"
        case .pornography: return "Adult content detected via Screen Time"
        case .socialMedia: return "Social media over your daily limit"
        case .lateNightScreen: return "Screen usage after your set bedtime"
        case .impulseSpending: return "Shopping apps opened during cooldown period"
        }
    }

    var systemImage: String {
        switch self {
        case .drivingAndTexting: return "car.fill"
        case .pornography: return "eye.slash.fill"
        case .socialMedia: return "iphone.gen3"
        case .lateNightScreen: return "moon.fill"
        case .impulseSpending: return "cart.fill"
        }
    }

    var color: String {
        switch self {
        case .drivingAndTexting: return "FF4444"
        case .pornography: return "9B59B6"
        case .socialMedia: return "3498DB"
        case .lateNightScreen: return "2ECC71"
        case .impulseSpending: return "F39C12"
        }
    }

    // App bundle IDs to monitor for each habit type
    var appBundleIDs: [String] {
        switch self {
        case .socialMedia:
            return [
                "com.apple.mobileslideshow",         // Instagram placeholder
                "com.burbn.instagram",               // Instagram
                "com.atebits.Tweetie2",             // Twitter/X
                "com.zhiliaoapp.musically",          // TikTok
                "com.facebook.Facebook",             // Facebook
                "com.reddit.Reddit",                  // Reddit
                "com.snapchat.snapchat",             // Snapchat
                "com.linkedin.LinkedIn"              // LinkedIn
            ]
        case .impulseSpending:
            return [
                "com.amazon.Amazon",
                "com.ebay.iphone.shopping",
                "com.etsy.etsy",
                "com.wish.WishShopping",
                "com.shein.sheingroup"
            ]
        case .pornography:
            return [] // Detected via Screen Time category, not specific apps
        case .drivingAndTexting:
            return [] // Detected via CoreMotion + screen state
        case .lateNightScreen:
            return [] // Detected via device activity schedule
        }
    }
}

// MARK: - Habit

struct Habit: Identifiable, Codable {
    var id: String = UUID().uuidString
    var type: HabitType
    var penaltyAmount: Double          // USD per breach
    var organizationID: String         // ID of org to donate to
    var isActive: Bool = true
    var createdAt: Date = Date()
    var totalBreaches: Int = 0
    var totalDonated: Double = 0.0

    // Social media specific
    var dailyLimitMinutes: Int = 30    // For social media habit
    var bedtime: Date = {             // For late night screen habit
        var components = DateComponents()
        components.hour = 23
        components.minute = 0
        return Calendar.current.date(from: components) ?? Date()
    }()
    var shoppingCooldownHours: Int = 24 // For impulse spending

    // Screen Time selection (stored as data for persistence)
    var screenTimeSelectionData: Data?
}

// MARK: - Breach

struct Breach: Identifiable, Codable {
    var id: String = UUID().uuidString
    var habitID: String
    var habitType: HabitType
    var detectedAt: Date = Date()
    var penaltyAmount: Double
    var organizationID: String
    var organizationName: String
    var paymentStatus: PaymentStatus = .pending
    var paymentIntentID: String?

    enum PaymentStatus: String, Codable {
        case pending = "pending"
        case charged = "charged"
        case failed = "failed"
        case refunded = "refunded"
    }
}
