import XCTest
@testable import Stampy

final class OrderAndPaymentTests: XCTestCase {
    func testOrderDraftTotalsQuantityAndSkipsUnpricedLines() throws {
        let draft = try OrderDraft.make(from: [
            SampleStamp.make(id: nil, name: "No id", price: 99, ownerId: "first-seller"),
            SampleStamp.make(id: "a", name: "Pair", price: 12.5, ownerId: "other", quantity: 2),
            SampleStamp.make(id: "b", name: "Single", price: 3, quantity: 1)
        ])

        XCTAssertEqual(draft.sellerId, "first-seller")
        XCTAssertEqual(draft.items.map(\.id), ["a", "b"])
        XCTAssertEqual(draft.totalPrice, 28, accuracy: 0.001)
    }

    func testOrderDraftRejectsAnEmptyCartAndACartWithNoPrices() {
        XCTAssertThrowsError(try OrderDraft.make(from: [])) { error in
            XCTAssertEqual(error.localizedDescription, "Cart is empty.")
        }

        XCTAssertThrowsError(try OrderDraft.make(from: [SampleStamp.make(price: nil)])) { error in
            XCTAssertEqual(error.localizedDescription, "No priced items in cart.")
        }
    }

    func testMissingSellerBecomesUnknown() throws {
        let draft = try OrderDraft.make(from: [SampleStamp.make(price: 4, ownerId: nil)])
        XCTAssertEqual(draft.sellerId, "unknown")
    }

    func testCardNumberExpiryAndCVVFormatting() {
        XCTAssertEqual(CardEntry.formatNumber("1234-5678 9012 3456 extra"), "1234 5678 9012 3456")
        XCTAssertEqual(CardEntry.formatExpiry("1226"), "12/26")
        XCTAssertEqual(CardEntry.formatExpiry("12"), "12")
        XCTAssertEqual(CardEntry.formatCVV("12ab3456"), "1234")
    }

    func testCardFormAcceptsTwelveToNineteenDigitsAndAThreeOrFourDigitCVV() {
        XCTAssertTrue(CardEntry.isValid(
            number: "4242 4242 4242 4242",
            name: "Ada Lovelace",
            expiry: "12/26",
            cvv: "123"
        ))
        XCTAssertTrue(CardEntry.isValid(
            number: "1234567890123456789",
            name: "Ada",
            expiry: "01/30",
            cvv: "1234"
        ))
        XCTAssertFalse(CardEntry.isValid(number: "424242424242", name: "   ", expiry: "12/26", cvv: "123"))
        XCTAssertFalse(CardEntry.isValid(number: "12345678901", name: "Ada", expiry: "12/26", cvv: "123"))
        XCTAssertFalse(CardEntry.isValid(number: "424242424242", name: "Ada", expiry: "1226", cvv: "123"))
        XCTAssertFalse(CardEntry.isValid(number: "424242424242", name: "Ada", expiry: "12/26", cvv: "12"))
    }

    func testPublishableKeyRejectsSecretsPlaceholdersAndBlankValues() {
        XCTAssertEqual(StripeConfig.normalizedPublishableKey("  pk_test_123  "), "pk_test_123")
        XCTAssertEqual(StripeConfig.normalizedPublishableKey("pk_live_replace_me"), "")
        XCTAssertEqual(StripeConfig.normalizedPublishableKey("$(STRIPE_PUBLISHABLE_KEY)"), "")
        XCTAssertEqual(StripeConfig.normalizedPublishableKey("sk_test_secret"), "")
        XCTAssertEqual(StripeConfig.normalizedPublishableKey("   "), "")
    }
}
