import Foundation
import Combine
import FirebaseAuth

@MainActor
final class AppViewModel: ObservableObject {
    @Published var currentUser: AppUser?
    @Published var hasCompletedOnboarding: Bool
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let firestore = FirestoreService.shared
    private let payment = PaymentService.shared
    private let monitor = HabitMonitorService.shared

    init() {
        self.hasCompletedOnboarding = UserDefaults.appGroup.bool(forKey: "onboardingComplete")

        // Load cached user
        if let data = UserDefaults.appGroup.data(forKey: "currentUser"),
           let user = try? JSONDecoder().decode(AppUser.self, from: data) {
            self.currentUser = user
        }

        // TODO: Restore Firebase Auth session
        // if let firebaseUser = Auth.auth().currentUser {
        //     Task { await self.fetchUserProfile(id: firebaseUser.uid) }
        // }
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

        // MOCK: Create demo user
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

        // Create Stripe customer
        if let customerID = try? await payment.createOrFetchCustomer(email: user.email, userID: user.id) {
            newUser.stripeCustomerID = customerID
        }

        // Save to Firestore
        try? await firestore.createUser(newUser)

        // Cache locally
        UserDefaults.appGroup.set(user.id, forKey: "userID")
        UserDefaults.appGroup.set(Date(), forKey: "joinDate")
        if let data = try? JSONEncoder().encode(newUser) {
            UserDefaults.appGroup.set(data, forKey: "currentUser")
        }

        currentUser = newUser
    }

    // MARK: - Onboarding

    func completeOnboarding() {
        UserDefaults.appGroup.set(true, forKey: "onboardingComplete")
        hasCompletedOnboarding = true
    }

    // MARK: - Profile Updates

    func updateDisplayName(_ name: String) async {
        guard var user = currentUser else { return }
        user.displayName = name
        currentUser = user

        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.appGroup.set(data, forKey: "currentUser")
        }
    }

    func toggleLeaderboardVisibility() async {
        guard var user = currentUser else { return }
        user.isPublicOnLeaderboard.toggle()
        currentUser = user
    }

    // MARK: - Sign Out

    func signOut() {
        // TODO: Auth.auth().signOut()
        currentUser = nil
        UserDefaults.appGroup.removeObject(forKey: "currentUser")
        UserDefaults.appGroup.removeObject(forKey: "userID")
        UserDefaults.appGroup.set(false, forKey: "onboardingComplete")
        hasCompletedOnboarding = false
        HabitMonitorService.shared.refreshMonitoring(habits: [])
    }
}
