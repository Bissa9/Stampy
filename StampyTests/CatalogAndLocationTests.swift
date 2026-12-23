import XCTest
@testable import Stampy

final class CatalogAndLocationTests: XCTestCase {
    func testBlankCountryIsNotALocationAndSearchIsCaseInsensitive() {
        XCTAssertNil(StampLocation(rawCountry: nil))
        XCTAssertNil(StampLocation(rawCountry: "   "))

        let france = StampLocation(rawCountry: "  France ")
        XCTAssertEqual(france?.country, "France")
        XCTAssertTrue(france?.matchesSearch("fran") == true)
        XCTAssertFalse(france?.matchesSearch("   ") == true)
        XCTAssertFalse(france?.matchesSearch("japan") == true)
    }

    func testIssuedInReturnsOnlyMatchingCountriesInCatalogOrder() {
        let stamps = [
            SampleStamp.make(id: "jp", name: "Cherry", country: "Japan"),
            SampleStamp.make(id: "blank", name: "Unknown", country: " "),
            SampleStamp.make(id: "fr", name: "Marianne", country: "france")
        ]

        let french = StampLocations.issued(in: "FRANCE", from: stamps)
        XCTAssertEqual(french.map(\.id), ["fr"])
        XCTAssertEqual(StampLocations.countries(in: stamps), ["Japan", "france"])
        XCTAssertTrue(StampLocations.issued(in: "  ", from: stamps).isEmpty)
    }

    func testCatalogSearchFindsAStampByItsCountry() {
        let stamps = [
            SampleStamp.make(id: "jp", name: "Cherry", country: "Japan", price: 8),
            SampleStamp.make(id: "fr", name: "Marianne", country: "France", price: 12)
        ]

        let matches = CatalogFilter.apply(stamps: stamps, selectedCategory: nil, searchText: "fran")
        XCTAssertEqual(matches.map(\.id), ["fr"])
    }

    func testPriceAndRareFilters() {
        let stamps = [
            SampleStamp.make(id: "cheap", name: "Cheap", price: 25, category: "Papers"),
            SampleStamp.make(id: "mid", name: "Mid", price: 40, tags: ["Rare"]),
            SampleStamp.make(id: "unknown", name: "Unknown", price: nil, category: "Papers"),
            SampleStamp.make(id: "dear", name: "Dear", price: 80, category: "Rare")
        ]

        let under25 = CatalogFilter.apply(stamps: stamps, selectedCategory: "Under $25", searchText: "")
        XCTAssertEqual(under25.map(\.id), ["cheap"])

        let under50 = CatalogFilter.apply(stamps: stamps, selectedCategory: "Under $50", searchText: "")
        XCTAssertEqual(under50.map(\.id), ["cheap", "mid"])

        let rare = CatalogFilter.apply(stamps: stamps, selectedCategory: "Rare", searchText: "")
        XCTAssertEqual(rare.map(\.id), ["mid", "dear"])
    }

    func testOldCategorySpellingsStillMatch() {
        XCTAssertEqual(MenuCategories.displayName(for: " envelops "), "Envelopes")
        XCTAssertEqual(MenuCategories.displayName(for: "Antient stamps"), "Ancient stamps")
        XCTAssertTrue(MenuCategories.matches("envelops", category: "Envelopes"))
        XCTAssertFalse(MenuCategories.matches("  ", category: "Envelopes"))
        XCTAssertFalse(MenuCategories.matches("Inks", category: "Papers"))

        let stamps = [
            SampleStamp.make(id: "old", name: "Old envelope", category: "Envelops", menuCategory: "Envelops")
        ]
        let filtered = CatalogFilter.apply(stamps: stamps, selectedCategory: "Envelopes", searchText: "")
        XCTAssertEqual(filtered.map(\.id), ["old"])
        XCTAssertEqual(CatalogFilter.categoryChips(from: stamps), ["All", "Envelopes"])
    }

    func testSearchMatchesYearAndPriceWithoutMatchingADifferentStamp() {
        let stamps = [
            SampleStamp.make(id: "old", name: "Black", year: 1840, price: 12),
            SampleStamp.make(id: "new", name: "Modern", year: 2020, price: 3)
        ]

        XCTAssertEqual(
            CatalogFilter.apply(stamps: stamps, selectedCategory: "All", searchText: "1840").map(\.id),
            ["old"]
        )
        XCTAssertEqual(
            CatalogFilter.apply(stamps: stamps, selectedCategory: nil, searchText: "12").map(\.id),
            ["old"]
        )
    }

    func testEmptyCatalogStillOffersTheAllChip() {
        XCTAssertEqual(CatalogFilter.categoryChips(from: []), ["All"])
    }
}
