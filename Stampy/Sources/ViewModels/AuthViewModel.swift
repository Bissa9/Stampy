//
//  AuthViewModel.swift
//  Stampy
//

import Foundation
import FirebaseAuth

protocol AuthenticationFormProtocol {
    var formIsValid: Bool { get }
}

@MainActor
class AuthViewModel: ObservableObject {
    @Published var userSession: FirebaseAuth.User?
    @Published var currentUser: User?
    @Published var isSignedIn = false
    @Published var isAuthTransitioning = false

    private let authService: any AuthenticationService

    init(authService: any AuthenticationService = AuthService(), startsSession: Bool = true) {
        self.authService = authService
        guard startsSession else { return }
        adoptSession()
        Task {
            try? await fetchUser()
        }
    }

    func signIn(email: String, password: String) async throws {
        try await authService.signIn(email: email, password: password)
        adoptSession()
        try await fetchUser()
    }

    func createUser(email: String, password: String, fullname: String) async throws {
        let user = try await authService.createUser(email: email, password: password, fullname: fullname)
        adoptSession()
        self.currentUser = user
    }

    func fetchUser() async throws {
        self.currentUser = try await authService.fetchUser()
    }

    func loadUserIfLoggedIn() async {
        guard authService.hasSession else { return }
        adoptSession()
        try? await fetchUser()
    }

    func signOut() {
        isAuthTransitioning = true
        try? authService.signOut()
        self.userSession = nil
        self.isSignedIn = false
        self.currentUser = nil
    }

    func deleteAccount() async throws {
        guard authService.hasSession else { return }
        isAuthTransitioning = true
        do {
            try await authService.deleteAccount()
            self.userSession = nil
            self.isSignedIn = false
            self.currentUser = nil
        } catch {
            isAuthTransitioning = false
            throw error
        }
    }

    func recordPayment(amount: Double) async {
        guard amount > 0, let uid = currentUser?.id else { return }
        do {
            try await authService.recordPayment(amount: amount, userId: uid)
            if var user = currentUser {
                user.paymentsTotal += amount
                currentUser = user
            }
        } catch {
            print("Failed to record payment:", error.localizedDescription)
        }
    }

    /// Copies the service session into published state.
    /// A fake service has no Firebase user, so `isSignedIn` follows `hasSession`.
    private func adoptSession() {
        isSignedIn = authService.hasSession
        if let service = authService as? AuthService {
            userSession = service.currentAuthUser
        } else {
            userSession = nil
        }
    }
}
