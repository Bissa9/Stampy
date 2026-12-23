import UIKit
import XCTest
@testable import Stampy

struct StubError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

enum SampleStamp {
    static func make(
        id: String? = "stamp-1",
        name: String = "Penny Black",
        description: String? = nil,
        country: String? = nil,
        year: Int? = nil,
        price: Double? = 10,
        category: String? = nil,
        menuCategory: String? = nil,
        ownerId: String? = "seller-1",
        tags: [String]? = nil,
        quantity: Int = 1
    ) -> Stamp {
        Stamp(
            id: id,
            name: name,
            description: description,
            country: country,
            year: year,
            price: price,
            imageURL: nil,
            category: category,
            menuCategory: menuCategory,
            ownerId: ownerId,
            tags: tags,
            createdAt: nil,
            quantity: quantity
        )
    }
}

enum SampleImage {
    static func pixel() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        }
    }
}

final class FakeAuthService: AuthenticationService {
    var hasSession = false
    var userToReturn: User?
    var signInError: Error?
    var createError: Error?
    var fetchError: Error?
    var signOutError: Error?
    var deleteError: Error?
    var paymentError: Error?
    private(set) var signInEmails: [String] = []
    private(set) var fetchCount = 0
    private(set) var recordedPayments: [(amount: Double, userId: String)] = []

    func signIn(email: String, password: String) async throws {
        if let signInError { throw signInError }
        signInEmails.append(email)
        hasSession = true
    }

    func createUser(email: String, password: String, fullname: String) async throws -> User {
        if let createError { throw createError }
        hasSession = true
        let user = User(id: "user-1", fullname: fullname, email: email, paymentsTotal: 0, balance: 0)
        userToReturn = user
        return user
    }

    func fetchUser() async throws -> User? {
        fetchCount += 1
        if let fetchError { throw fetchError }
        return userToReturn
    }

    func signOut() throws {
        if let signOutError { throw signOutError }
        hasSession = false
    }

    func deleteAccount() async throws {
        if let deleteError { throw deleteError }
        hasSession = false
    }

    func recordPayment(amount: Double, userId: String) async throws {
        if let paymentError { throw paymentError }
        recordedPayments.append((amount, userId))
    }
}

final class FakeStampService: StampCatalogServing {
    var stamps: [Stamp] = []
    var fetchError: Error?
    var uploadError: Error?
    private(set) var uploadedNames: [String] = []

    func fetchStamps() async throws -> [Stamp] {
        if let fetchError { throw fetchError }
        return stamps
    }

    func uploadStamp(image: UIImage, name: String, description: String?, menuCategory: String?) async throws {
        if let uploadError { throw uploadError }
        uploadedNames.append(name)
    }
}

/// Holds `uploadStamp` open until the test releases it, so a test can look at `isUploading`.
final class GateStampService: StampCatalogServing {
    let started: XCTestExpectation
    private var releaseContinuation: CheckedContinuation<Void, Never>?

    init(started: XCTestExpectation) {
        self.started = started
    }

    func fetchStamps() async throws -> [Stamp] { [] }

    func uploadStamp(image: UIImage, name: String, description: String?, menuCategory: String?) async throws {
        await withCheckedContinuation { continuation in
            releaseContinuation = continuation
            started.fulfill()
        }
    }

    func release() {
        releaseContinuation?.resume()
        releaseContinuation = nil
    }
}
