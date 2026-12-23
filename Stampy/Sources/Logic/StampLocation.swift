//
//  StampLocation.swift
//  Stampy
//
//  A stamp's location in this app is the country that issued it.
//  The catalog does not read the device's GPS position.
//

import Foundation

struct StampLocation: Equatable {
    let country: String

    init?(rawCountry: String?) {
        guard let rawCountry else { return nil }
        let trimmed = rawCountry.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        self.country = trimmed
    }

    /// Same containment rule the catalog search uses for a stamp's country.
    func matchesSearch(_ query: String) -> Bool {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return false }
        return country.lowercased().contains(needle)
    }
}

enum StampLocations {
    /// Stamps whose issuing country matches the query. Blank queries match nothing,
    /// so a location filter is never treated as "show the whole catalog".
    static func issued(in countryQuery: String, from stamps: [Stamp]) -> [Stamp] {
        stamps.filter { stamp in
            StampLocation(rawCountry: stamp.country)?.matchesSearch(countryQuery) == true
        }
    }

    /// Unique issuing countries, in the order they first appear.
    static func countries(in stamps: [Stamp]) -> [String] {
        var seen = Set<String>()
        var ordered: [String] = []
        for stamp in stamps {
            guard let location = StampLocation(rawCountry: stamp.country) else { continue }
            let key = location.country.lowercased()
            if seen.insert(key).inserted {
                ordered.append(location.country)
            }
        }
        return ordered
    }
}
