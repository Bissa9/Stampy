//
//  CardEntry.swift
//  Stampy
//
//  Formatting and validation for the card form. Stripe still confirms the card.
//  These checks only decide whether Pay now is enabled.
//

import Foundation

enum CardEntry {
    static func isValid(number: String, name: String, expiry: String, cvv: String) -> Bool {
        let digits = number.filter(\.isNumber)
        let hasValidCard = digits.count >= 12 && digits.count <= 19
        let hasValidName = !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasValidExpiry = expiry.count == 5
        let hasValidCVV = cvv.count == 3 || cvv.count == 4
        return hasValidCard && hasValidName && hasValidExpiry && hasValidCVV
    }

    static func formatNumber(_ value: String) -> String {
        let digits = value.filter(\.isNumber).prefix(19)
        var formatted = ""
        for (index, char) in digits.enumerated() {
            if index > 0 && index % 4 == 0 {
                formatted.append(" ")
            }
            formatted.append(char)
        }
        return formatted
    }

    static func formatExpiry(_ value: String) -> String {
        let digits = String(value.filter(\.isNumber).prefix(4))
        if digits.count <= 2 {
            return digits
        }
        let month = digits.prefix(2)
        let year = digits.suffix(digits.count - 2)
        return "\(month)/\(year)"
    }

    static func formatCVV(_ value: String) -> String {
        String(value.filter(\.isNumber).prefix(4))
    }
}
