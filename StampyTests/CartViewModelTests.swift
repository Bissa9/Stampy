import XCTest
@testable import Stampy

final class CartViewModelTests: XCTestCase {
    private var suiteName = ""
    private var storage: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "stampy.tests.cart.\(UUID().uuidString)"
        storage = UserDefaults(suiteName: suiteName)
        storage.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        storage.removePersistentDomain(forName: suiteName)
        storage = nil
        super.tearDown()
    }

    func testAddItemStartsAtOneThenIncrementsTheSameStamp() {
        let cart = CartViewModel(storage: storage)
        let stamp = SampleStamp.make(quantity: 4)

        cart.addItem(stamp)
        cart.addItem(stamp)

        XCTAssertEqual(cart.items.count, 1)
        XCTAssertEqual(cart.items[0].quantity, 2)
        XCTAssertEqual(cart.itemCount, 2)
    }

    func testAddItemWithoutAnIdCreatesSeparateLines() {
        let cart = CartViewModel(storage: storage)

        cart.addItem(SampleStamp.make(id: nil, name: "One"))
        cart.addItem(SampleStamp.make(id: nil, name: "Two"))

        XCTAssertEqual(cart.items.count, 2)
        XCTAssertEqual(cart.items.map(\.quantity), [1, 1])
        XCTAssertNotNil(cart.items[0].id)
        XCTAssertNotEqual(cart.items[0].id, cart.items[1].id)
    }

    func testTotalMultipliesPriceByQuantityAndSkipsAMissingPrice() {
        let cart = CartViewModel(storage: storage)
        cart.addItem(SampleStamp.make(id: "a", price: 2.5))
        cart.addItem(SampleStamp.make(id: "b", price: nil))
        cart.increaseQuantity(for: cart.items[0])

        XCTAssertEqual(cart.totalPrice, 5, accuracy: 0.001)
    }

    func testDecreaseQuantityRemovesTheLineAtOne() {
        let cart = CartViewModel(storage: storage)
        let stamp = SampleStamp.make()
        cart.addItem(stamp)
        cart.increaseQuantity(for: stamp)

        cart.decreaseQuantity(for: stamp)
        XCTAssertEqual(cart.items.first?.quantity, 1)

        cart.decreaseQuantity(for: stamp)
        XCTAssertTrue(cart.items.isEmpty)
    }

    func testRemoveAndClearLeaveFavoritesAlone() {
        let cart = CartViewModel(storage: storage)
        let stamp = SampleStamp.make()
        cart.addItem(stamp)
        cart.toggleFavorite(stamp)

        cart.removeItem(stamp)
        XCTAssertTrue(cart.items.isEmpty)
        XCTAssertTrue(cart.isFavorite(stamp))

        cart.addItem(stamp)
        cart.clear()
        XCTAssertTrue(cart.items.isEmpty)
        XCTAssertEqual(cart.favoriteStamps.count, 1)
    }

    func testFavoriteIgnoresAStampWithNoIdAndTogglesOff() {
        let cart = CartViewModel(storage: storage)
        let unnamed = SampleStamp.make(id: nil)

        XCTAssertFalse(cart.isFavorite(unnamed))
        cart.toggleFavorite(unnamed)
        XCTAssertTrue(cart.favoriteStamps.isEmpty)

        let stamp = SampleStamp.make(quantity: 0)
        cart.toggleFavorite(stamp)
        XCTAssertEqual(cart.favoriteStamps.first?.quantity, 1)
        cart.toggleFavorite(stamp)
        XCTAssertFalse(cart.isFavorite(stamp))
    }

    func testRecordPurchasedAddsQuantitiesForTheSameStamp() {
        let cart = CartViewModel(storage: storage)
        cart.recordPurchased([
            SampleStamp.make(quantity: 2),
            SampleStamp.make(id: nil, name: "Skip me", quantity: 9),
            SampleStamp.make(quantity: 3)
        ])

        XCTAssertEqual(cart.purchasedStamps.count, 1)
        XCTAssertEqual(cart.purchasedStamps[0].quantity, 5)
    }

    func testCartIsRestoredFromTheSameStore() {
        let first = CartViewModel(storage: storage)
        first.addItem(SampleStamp.make(name: "Saved"))
        first.toggleFavorite(SampleStamp.make(id: "fav", name: "Loved"))
        first.recordPurchased([SampleStamp.make(id: "bought", name: "Bought")])

        let second = CartViewModel(storage: storage)

        XCTAssertEqual(second.items.map(\.name), ["Saved"])
        XCTAssertEqual(second.favoriteStamps.map(\.name), ["Loved"])
        XCTAssertEqual(second.purchasedStamps.map(\.name), ["Bought"])
    }
}
