//
//  CatalogFilter.swift
//  Stampy
//
//  Category chips and the home-screen search. Kept out of the view so the
//  rules can be tested without rendering SwiftUI.
//

import Foundation

enum CatalogFilter {
    static let preferredCategoryOrder = [
        "All",
        "Rubbers",
        "Inks",
        "Paris stamps",
        "Envelopes",
        "Ancient stamps",
        "Papers",
        "Rare",
        "New Arrivals",
        "Under $25",
        "Under $50"
    ]

    static func apply(stamps: [Stamp], selectedCategory: String?, searchText: String) -> [Stamp] {
        let categoryFiltered = filterByCategory(stamps, selectedCategory: selectedCategory)
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return categoryFiltered }
        return categoryFiltered.filter { stampMatchesSearch($0, query: query) }
    }

    static func categoryChips(from stamps: [Stamp]) -> [String] {
        let existing = Set(
            stamps.compactMap {
                $0.category?.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            .filter { !$0.isEmpty }
            .map(MenuCategories.displayName)
        )

        var combined: [String] = []
        for category in preferredCategoryOrder where category == "All" || existing.contains(category) {
            combined.append(category)
        }

        let leftovers = existing
            .filter { !combined.contains($0) }
            .sorted()
        combined.append(contentsOf: leftovers)
        return combined.isEmpty ? ["All"] : combined
    }

    private static func filterByCategory(_ stamps: [Stamp], selectedCategory: String?) -> [Stamp] {
        guard let category = selectedCategory, category != "All" else { return stamps }
        let lowered = category.lowercased()
        return stamps.filter { stamp in
            let stampCategory = stamp.category?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
            switch lowered {
            case "rare":
                return stamp.tags?.contains(where: { $0.lowercased() == "rare" }) == true
                    || stampCategory == "rare"
            case "new arrivals":
                return true
            case "under $25":
                return (stamp.price ?? .greatestFiniteMagnitude) <= 25
            case "under $50":
                return (stamp.price ?? .greatestFiniteMagnitude) <= 50
            default:
                return MenuCategories.matches(stamp.category, category: category)
                    || MenuCategories.matches(stamp.menuCategory, category: category)
            }
        }
    }

    private static func stampMatchesSearch(_ stamp: Stamp, query: String) -> Bool {
        let q = query.lowercased()
        if stamp.name.lowercased().contains(q) { return true }
        if let description = stamp.description, description.lowercased().contains(q) { return true }
        if let category = stamp.category, category.lowercased().contains(q) { return true }
        if let menuCategory = stamp.menuCategory, menuCategory.lowercased().contains(q) { return true }
        if let location = StampLocation(rawCountry: stamp.country), location.matchesSearch(query) { return true }
        if let tags = stamp.tags, tags.contains(where: { $0.lowercased().contains(q) }) { return true }
        if let year = stamp.year, String(year).contains(query) { return true }
        if let price = stamp.price {
            let priceStr = String(format: "%.2f", price)
            if priceStr.contains(query) || String(Int(price)) == query { return true }
        }
        return false
    }
}
