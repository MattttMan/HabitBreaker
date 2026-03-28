# HabitBreaker 💀

> Break your bad habits — or pay the price. Automatically.

HabitBreaker uses Apple's Screen Time API to detect bad habits in the background and automatically charges your card, donating the money to an organization you despise.

---

## Features

| Feature | Description |
|---|---|
| **5 Habit Types** | Driving & texting, pornography, social media, late-night screen time, impulse spending |
| **Automated Detection** | Screen Time API + CoreMotion + CoreLocation — no manual logging |
| **Financial Stakes** | $1–$500 penalty per breach, customizable per habit |
| **Disliked Org Donations** | Money goes straight to whoever you hate most |
| **Push Notifications** | Instant alert the moment a breach is detected |
| **Public Leaderboard** | See who's donated the most (and broken the most habits) |
| **Streak Tracking** | Days since your last breach |
| **Stripe Payments** | Secure card processing, automatic payouts to organizations |

---

## Architecture

```
HabitBreaker/           iOS app (SwiftUI)
├── Models/             Habit, Organization, Breach, AppUser
├── ViewModels/         AppViewModel, HabitsViewModel, LeaderboardViewModel
├── Views/              All SwiftUI screens
└── Services/
    ├── ScreenTimeService.swift      Family Controls API
    ├── HabitMonitorService.swift    Breach orchestration
    ├── PaymentService.swift         Stripe integration
    ├── FirestoreService.swift       Firebase backend
    └── NotificationService.swift   Push notifications

HabitBreakerMonitor/    DeviceActivity extension (out-of-process)
└── DeviceActivityMonitorExtension.swift

backend/                Node.js + Stripe API
└── server.js           Payment processing endpoints
```

### How Breach Detection Works

```
[Screen Time API]
      │
      ▼
[DeviceActivityMonitor Extension] ← runs out-of-process
      │  writes PendingBreach to App Group
      ▼
[HabitBreakerApp] ← picks up on foreground
      │
      ├─► [PaymentService] → Stripe charge → Transfer to org
      ├─► [NotificationService] → Push notification
      └─► [FirestoreService] → Update leaderboard
```

---

## Quick Start

```bash
chmod +x setup.sh
./setup.sh
```

Then follow the printed checklist. See sections below for detail.

---

## Prerequisites

- Xcode 15+
- iOS 17+ device (Screen Time API requires physical hardware)
- Apple Developer Program membership
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

---

## Setup

### 1. Generate Xcode Project

```bash
xcodegen generate
open HabitBreaker.xcodeproj
```

### 2. Firebase

1. Create project at [console.firebase.google.com](https://console.firebase.google.com)
2. Add iOS app: bundle ID `com.habitbreaker.app`
3. Download `GoogleService-Info.plist` → drag into Xcode (HabitBreaker target)
4. Create Firestore database (Start in production mode)
5. Uncomment `FirebaseApp.configure()` in `HabitBreakerApp.swift`
6. Uncomment the Firestore calls in `FirestoreService.swift`

**Firestore rules:**
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userID} {
      allow read, write: if request.auth != null && request.auth.uid == userID;
      match /habits/{habitID} { allow read, write: if request.auth.uid == userID; }
      match /breaches/{breachID} { allow read, write: if request.auth.uid == userID; }
    }
    match /leaderboard/{userID} {
      allow read: if true;
      allow write: if request.auth != null && request.auth.uid == userID;
    }
  }
}
```

### 3. Stripe

1. Create account at [stripe.com](https://stripe.com)
2. Get publishable key: Dashboard → Developers → API Keys
3. Replace `pk_test_YOUR_STRIPE_KEY_HERE` in `PaymentService.swift`
4. Deploy the backend:

```bash
cd backend
npm install
cp .env.example .env
# Edit .env with your Stripe secret key
npm start
```

5. Update `backendURL` in `PaymentService.swift` with your deployed URL

For organization payouts, set up [Stripe Connect](https://stripe.com/connect) accounts for each organization and replace the `stripeAccountID` values in `Organization.swift`.

### 4. Apple Developer

- **Team ID**: Replace `YOUR_TEAM_ID` in `project.yml`
- **Family Controls Entitlement**: Apply at [developer.apple.com/contact/request/family-controls-distribution](https://developer.apple.com/contact/request/family-controls-distribution)
- **App Group**: Enable `group.com.habitbreaker.app` in your Developer Portal
- **Push Notifications**: Enable in Xcode → Signing & Capabilities

---

## Habit Types

### Social Media
Monitors apps via `FamilyActivityPicker`. Triggers breach when daily limit (default: 30 min) is exceeded.

### Late-Night Screen Time
Monitors all screen activity between user's set bedtime and 6 AM. Any usage over 5 minutes triggers a breach.

### Pornography
Uses Screen Time's adult content category detection. Triggers on any access attempt.

### Impulse Spending
Monitors selected shopping apps. Triggers after 2 minutes in app during cooldown period.

### Driving & Texting
Combines CoreMotion (automotive activity) + CoreLocation (speed > 15 mph) + screen usage detection.

---

## Leaderboard

The public leaderboard shows:
- **Most Donated**: Total money sent to organizations
- **Most Breaches**: Most habit violations (hall of shame)
- **Longest Streak**: Current days without a breach

Users can opt out in Profile → Privacy settings.

---

## Tech Stack

| Layer | Technology |
|---|---|
| UI | SwiftUI |
| Detection | FamilyControls, DeviceActivity, ManagedSettings |
| Motion/Location | CoreMotion, CoreLocation |
| Payments | Stripe iOS SDK + Node.js backend |
| Database | Firebase Firestore |
| Auth | Firebase Auth (Apple/Google sign-in) |
| Notifications | UserNotifications |

---

## License

MIT
