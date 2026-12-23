import Foundation
import FirebaseFirestore


final class OrderService {
    private let db = Firestore.firestore()

    /// Creates an order document and returns its ID.
    @discardableResult
    func createOrder(
        from stamps: [Stamp],
        buyerId: String,
        paymentMethod: OrderPaymentMethod
    ) async throws -> String {
        let draft = try OrderDraft.make(from: stamps)
        let now = Timestamp(date: Date())

        let order = Order(
            id: nil,
            buyerId: buyerId,
            sellerId: draft.sellerId,
            items: draft.items,
            totalPrice: draft.totalPrice,
            status: .pending,
            paymentMethod: paymentMethod.rawValue,
            stripePaymentIntentId: nil,
            createdAt: now,
            updatedAt: nil,
            shippingAddress: nil,
            notes: nil
        )

        let ref = db.collection("orders").document()
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            do {
                try ref.setData(from: order) { error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: ())
                    }
                }
            } catch {
                continuation.resume(throwing: error)
            }
        }
        return ref.documentID
    }

    func markOrderPaid(orderId: String) async throws {
        try await db.collection("orders").document(orderId).updateData([
            "status": OrderStatus.paid.rawValue,
            "updatedAt": Timestamp(date: Date()),
        ])
    }
}
