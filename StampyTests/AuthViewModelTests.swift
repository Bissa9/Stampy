import XCTest
@testable import Stampy

@MainActor
final class AuthViewModelTests: XCTestCase {
    func testLoginAndRegistrationRules() {
        XCTAssertFalse(AuthFormRules.loginIsValid(email: "ada@example.com", password: "1234567"))
        XCTAssertTrue(AuthFormRules.loginIsValid(email: "ada@example.com", password: "12345678"))
        XCTAssertFalse(AuthFormRules.loginIsValid(email: "ada.example.com", password: "12345678"))

        XCTAssertFalse(AuthFormRules.registrationIsValid(
            fullName: "",
            email: "ada@example.com",
            password: "12345678",
            confirmPassword: "12345678"
        ))
        XCTAssertFalse(AuthFormRules.registrationIsValid(
            fullName: "Ada",
            email: "ada@example.com",
            password: "12345678",
            confirmPassword: "12345679"
        ))
        XCTAssertTrue(AuthFormRules.registrationIsValid(
            fullName: "Ada",
            email: "ada@example.com",
            password: "12345678",
            confirmPassword: "12345678"
        ))
    }

    func testSignInPublishesTheProfile() async throws {
        let auth = FakeAuthService()
        auth.userToReturn = User(id: "user-1", fullname: "Ada Lovelace", email: "ada@example.com")
        let viewModel = AuthViewModel(authService: auth, startsSession: false)

        try await viewModel.signIn(email: "ada@example.com", password: "12345678")

        XCTAssertTrue(viewModel.isSignedIn)
        XCTAssertEqual(viewModel.currentUser?.fullname, "Ada Lovelace")
        XCTAssertEqual(auth.signInEmails, ["ada@example.com"])
        XCTAssertEqual(auth.fetchCount, 1)
    }

    func testSignInFailureLeavesThePersonSignedOut() async {
        let auth = FakeAuthService()
        auth.signInError = StubError(message: "Wrong password.")
        let viewModel = AuthViewModel(authService: auth, startsSession: false)

        do {
            try await viewModel.signIn(email: "ada@example.com", password: "12345678")
            XCTFail("Sign-in should throw")
        } catch {
            XCTAssertEqual(error.localizedDescription, "Wrong password.")
        }

        XCTAssertFalse(viewModel.isSignedIn)
        XCTAssertNil(viewModel.currentUser)
    }

    func testCreateUserStoresTheNewProfile() async throws {
        let auth = FakeAuthService()
        let viewModel = AuthViewModel(authService: auth, startsSession: false)

        try await viewModel.createUser(email: "ada@example.com", password: "12345678", fullname: "Ada")

        XCTAssertTrue(viewModel.isSignedIn)
        XCTAssertEqual(viewModel.currentUser?.email, "ada@example.com")
        XCTAssertEqual(viewModel.currentUser?.fullname, "Ada")
    }

    func testSignOutClearsLocalStateEvenWhenTheServiceThrows() {
        let auth = FakeAuthService()
        auth.hasSession = true
        auth.signOutError = StubError(message: "Network")
        let viewModel = AuthViewModel(authService: auth, startsSession: false)
        viewModel.isSignedIn = true
        viewModel.currentUser = User(id: "user-1", fullname: "Ada", email: "ada@example.com")

        viewModel.signOut()

        XCTAssertFalse(viewModel.isSignedIn)
        XCTAssertNil(viewModel.currentUser)
        XCTAssertTrue(viewModel.isAuthTransitioning)
    }

    func testDeleteAccountDoesNothingWithoutASession() async throws {
        let auth = FakeAuthService()
        let viewModel = AuthViewModel(authService: auth, startsSession: false)

        try await viewModel.deleteAccount()

        XCTAssertFalse(viewModel.isAuthTransitioning)
        XCTAssertFalse(viewModel.isSignedIn)
    }

    func testDeleteAccountFailureStopsTheTransitionAndStaysSignedIn() async {
        let auth = FakeAuthService()
        auth.hasSession = true
        auth.deleteError = StubError(message: "Try again.")
        let viewModel = AuthViewModel(authService: auth, startsSession: false)
        viewModel.isSignedIn = true

        do {
            try await viewModel.deleteAccount()
            XCTFail("Delete should throw")
        } catch {
            XCTAssertEqual(error.localizedDescription, "Try again.")
        }

        XCTAssertFalse(viewModel.isAuthTransitioning)
        XCTAssertTrue(viewModel.isSignedIn)
    }

    func testRecordPaymentUpdatesTheLocalTotalAndIgnoresInvalidAmounts() async {
        let auth = FakeAuthService()
        let viewModel = AuthViewModel(authService: auth, startsSession: false)
        viewModel.currentUser = User(id: "user-1", fullname: "Ada", email: "ada@example.com", paymentsTotal: 3, balance: 0)

        await viewModel.recordPayment(amount: 0)
        await viewModel.recordPayment(amount: -5)
        XCTAssertTrue(auth.recordedPayments.isEmpty)
        XCTAssertEqual(viewModel.currentUser?.paymentsTotal ?? 0, 3, accuracy: 0.001)

        await viewModel.recordPayment(amount: 2.5)
        XCTAssertEqual(auth.recordedPayments.map(\.amount), [2.5])
        XCTAssertEqual(viewModel.currentUser?.paymentsTotal ?? 0, 5.5, accuracy: 0.001)

        auth.paymentError = StubError(message: "Offline")
        await viewModel.recordPayment(amount: 1)
        XCTAssertEqual(viewModel.currentUser?.paymentsTotal ?? 0, 5.5, accuracy: 0.001)
    }

    func testRecordPaymentWithoutAProfileDoesNotCallTheService() async {
        let auth = FakeAuthService()
        let viewModel = AuthViewModel(authService: auth, startsSession: false)

        await viewModel.recordPayment(amount: 10)

        XCTAssertTrue(auth.recordedPayments.isEmpty)
    }

    func testLoadUserIfLoggedInSkipsASignedOutService() async {
        let auth = FakeAuthService()
        let viewModel = AuthViewModel(authService: auth, startsSession: false)

        await viewModel.loadUserIfLoggedIn()

        XCTAssertEqual(auth.fetchCount, 0)
        XCTAssertFalse(viewModel.isSignedIn)
    }

    func testInitialsUseTheAbbreviatedName() {
        let user = User(id: "1", fullname: "Ada Lovelace", email: "ada@example.com")
        XCTAssertEqual(user.initials, "AL")
        XCTAssertEqual(User(id: "2", fullname: "", email: "a@b.c").initials, "")
    }
}
