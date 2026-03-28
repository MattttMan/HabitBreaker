import Foundation

// MARK: - Payment Service
// Uses Stripe to charge users and transfer funds to organizations.
// SETUP REQUIRED:
//   1. Create a Stripe account at https://stripe.com
//   2. Set up a backend endpoint (see /backend/README.md) that creates PaymentIntents
//   3. Replace STRIPE_PUBLISHABLE_KEY with your actual key
//   4. For organization payouts, set up Stripe Connect accounts for each org

final class PaymentService: ObservableObject {
    static let shared = PaymentService()

    // MARK: - Configuration
    // Replace with your actual Stripe publishable key
    private let stripePublishableKey = "pk_test_YOUR_STRIPE_KEY_HERE"

    // Your backend API URL for creating payment intents
    // See /backend/ directory for the Node.js backend
    private let backendURL = "https://your-backend.example.com"

    @Published var isProcessingPayment = false
    @Published var hasPaymentMethod = false
    @Published var lastFourDigits: String?

    private init() {
        // In production: Stripe.defaultPublishableKey = stripePublishableKey
    }

    // MARK: - Setup Payment Method

    /// Present Stripe's payment sheet for the user to add a card
    func setupPaymentMethod(customerID: String) async throws -> Bool {
        // TODO: Call your backend to create a SetupIntent
        // let setupIntentSecret = try await fetchSetupIntent(customerID: customerID)
        // Present Stripe PaymentSheet for setup
        // On success: hasPaymentMethod = true

        // MOCK: Simulate success after 1 second
        try await Task.sleep(nanoseconds: 1_000_000_000)
        await MainActor.run {
            self.hasPaymentMethod = true
            self.lastFourDigits = "4242"
        }
        return true
    }

    // MARK: - Charge for Breach

    /// Charges the user's card and transfers to the organization's Stripe Connect account
    func chargeForBreach(
        amount: Double,
        organizationStripeAccountID: String,
        description: String
    ) async throws -> String {
        await MainActor.run { self.isProcessingPayment = true }
        defer { Task { await MainActor.run { self.isProcessingPayment = false } } }

        // Convert to cents
        let amountCents = Int(amount * 100)

        // TODO: Call your backend to create and confirm a PaymentIntent
        // The backend should:
        //   1. Create a PaymentIntent with transfer_data.destination = organizationStripeAccountID
        //   2. Confirm using the customer's stored payment method
        //   3. Return the PaymentIntent ID

        // Example backend request:
        // let body = [
        //     "amount": amountCents,
        //     "currency": "usd",
        //     "customer_id": customerID,
        //     "destination": organizationStripeAccountID,
        //     "description": description
        // ]
        // let response = try await post("\(backendURL)/charge-breach", body: body)
        // return response["payment_intent_id"]

        // MOCK: Simulate network call
        try await Task.sleep(nanoseconds: 1_500_000_000)
        let mockPaymentIntentID = "pi_mock_\(UUID().uuidString.prefix(8))"
        print("[Payment] Charged $\(amount) for: \(description)")
        return mockPaymentIntentID
    }

    // MARK: - Stripe Customer

    func createOrFetchCustomer(email: String, userID: String) async throws -> String {
        // TODO: Call backend: POST /create-customer { email, metadata: { userID } }
        // Returns Stripe customer ID

        // MOCK:
        return "cus_mock_\(userID.prefix(8))"
    }

    // MARK: - Private Helpers

    private func post(_ url: String, body: [String: Any]) async throws -> [String: Any] {
        guard let parsedURL = URL(string: url) else { throw PaymentError.networkError }
        var request = URLRequest(url: parsedURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw PaymentError.serverError
        }
        return try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
    }
}

enum PaymentError: LocalizedError {
    case noPaymentMethod
    case serverError
    case insufficientFunds
    case networkError

    var errorDescription: String? {
        switch self {
        case .noPaymentMethod: return "No payment method on file. Add a card in Settings."
        case .serverError: return "Payment server error. Please try again."
        case .insufficientFunds: return "Payment declined. Check your card."
        case .networkError: return "Network error. Check your connection."
        }
    }
}
