import Foundation
import Combine

@MainActor
final class AppViewModel: ObservableObject {
    @Published var currentUser: AppUser?
    @Published var hasCompletedOnboarding: Bool
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let firestore = FirestoreService.shared
    private let payment = PaymentService.shared
    private var statsObserver: NSObjectProtocol?

    init() {
        self.hasCompletedOnboarding = UserDefaults.appGroup.bool(forKey: "onboardingComplete")

        if let data = UserDefaults.appGroup.data(forKey: "currentUser"),
           let user = try? JSONDecoder().decode(AppUser.self, from: data) {
            self.currentUser = user
        }

        // TODO: Restore Firebase Auth session
        // if let firebaseUser = Auth.auth().currentUser {
        //     Task { await self.fetchUserProfile(id: firebaseUser.uid) }
        // }

        observeBreachStats()
    }

    // MARK: - Breach Stats Observer
    // Keeps in-memory AppUser stats in sync whenever HabitMonitorService processes a breach

    private func observeBreachStats() {
        statsObserver = NotificationCenter.default.addObserver(
            forName: .habitBreakerStatsDidChange,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard var user = self?.currentUser else { return }
            if let breaches = note.userInfo?["breaches"] as? Int { user.totalBreaches = breaches }
            if let donated = note.userInfo?["donated"] as? Double { user.totalDonated = donated }
            if let streak = note.userInfo?["streak"] as? Int { user.currentStreak = streak }
            self?.currentUser = user
            self?.persistCurrentUser(user)
        }
    }

    // MARK: - Authentication

    func signInWithApple() async {
        isLoading = true
        defer { isLoading = false }

        // TODO: Implement Sign in with Apple
        // 1. Use ASAuthorizationAppleIDProvider
        // 2. Create Firebase credential: OAuthProvider.credential(withProviderID: "apple.com", ...)
        // 3. Auth.auth().signIn(with: credential)
        // 4. Create/fetch user profile in Firestore

        let mockUser = AppUser(
            id: "demo_\(UUID().uuidString.prefix(8))",
            displayName: "Demo User",
            email: "demo@habitbreaker.app"
        )
        await setupNewUser(mockUser)
    }

    func signInWithGoogle() async {
        isLoading = true
        defer { isLoading = false }

        // TODO: Implement Google Sign In
        // 1. Use GoogleSignIn SDK
        // 2. Create Firebase credential
        // 3. Auth.auth().signIn(with: credential)

        let mockUser = AppUser(
            id: "demo_google_\(UUID().uuidString.prefix(8))",
            displayName: "Google User",
            email: "google@habitbreaker.app"
        )
        await setupNewUser(mockUser)
    }

    private func setupNewUser(_ user: AppUser) async {
        var newUser = user

        if let customerID = try? await payment.createOrFetchCustomer(email: user.email, userID: user.id) {
            newUser.stripeCustomerID = customerID
        }

        try? await firestore.createUser(newUser)

        UserDefaults.appGroup.set(user.id, forKey: "userID")
        UserDefaults.appGroup.set(user.displayName, forKey: "displayName")
        UserDefaults.appGroup.set(Date(), forKey: "joinDate")
        persistCurrentUser(newUser)

        currentUser = newUser
    }

    // MARK: - Onboarding

    func completeOnboarding() {
        UserDefaults.appGroup.set(true, forKey: "onboardingComplete")
        hasCompletedOnboarding = true
    }

    // MARK: - Profile Updates

    func updateDisplayName(_ name: String) async {
        guard !name.isEmpty, var user = currentUser else { return }
        user.displayName = name
        currentUser = user
        UserDefaults.appGroup.set(name, forKey: "displayName")
        persistCurrentUser(user)
        // Sync display name to Firestore so leaderboard shows updated name
        try? await firestore.createUser(user)
    }

    func toggleLeaderboardVisibility() async {
        guard var user = currentUser else { return }
        user.isPublicOnLeaderboard.toggle()
        currentUser = user
        persistCurrentUser(user)
    }

    /// Called from PaymentSetupView after Stripe setup succeeds
    func updatePaymentMethod(hasPaymentMethod: Bool, lastFour: String? = nil) {
        guard var user = currentUser else { return }
        user.hasPaymentMethod = hasPaymentMethod
        currentUser = user
        persistCurrentUser(user)
    }

    // MARK: - Sign Out

    func signOut() {
        // TODO: Auth.auth().signOut()
        if let observer = statsObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        currentUser = nil
        UserDefaults.appGroup.removeObject(forKey: "currentUser")
        UserDefaults.appGroup.removeObject(forKey: "userID")
        UserDefaults.appGroup.removeObject(forKey: "displayName")
        UserDefaults.appGroup.set(false, forKey: "onboardingComplete")
        hasCompletedOnboarding = false
        HabitMonitorService.shared.refreshMonitoring(habits: [])
    }

    // MARK: - Persistence

    private func persistCurrentUser(_ user: AppUser) {
        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.appGroup.set(data, forKey: "currentUser")
        }
    }
}
