//
//  OrderDraft.swift
//  Stampy
//
//  Turns cart stamps into the lines and total stored on an order.
//  Firestore is not involved; OrderService persists the result.
//

import Foundation

enum OrderDraftError: LocalizedError {
    case emptyCart
    case noPricedItems

    var errorDescription: String? {
        switch self {
        case .emptyCart:
            return "Cart is empty."
        case .noPricedItems:
            return "No priced items in cart."
        }
    }
}

struct OrderDraft {
    let items: [OrderItem]
    let totalPrice: Double
    let sellerId: String

    static func make(from stamps: [Stamp]) throws -> OrderDraft {
        guard !stamps.isEmpty else {
            throw OrderDraftError.emptyCart
        }

        let items: [OrderItem] = stamps.compactMap { stamp in
            guard
                let id = stamp.id,
                let price = stamp.price
            else {
                return nil
            }

            return OrderItem(
                id: id,
                name: stamp.name,
                imageURL: stamp.imageURL,
                price: price,
                quantity: stamp.quantity
            )
        }

        guard !items.isEmpty else {
            throw OrderDraftError.noPricedItems
        }

        let total = items.reduce(0) { $0 + ($1.price * Double($1.quantity)) }
        let sellerId = stamps.first?.ownerId ?? "unknown"
        return OrderDraft(items: items, totalPrice: total, sellerId: sellerId)
    }
}
