//
//  OrderRepository.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import FirebaseFirestore

protocol OrderRepository {
    func listenOrders(forEquipment equipmentId: String,
                      onUpdate: @escaping ([Order]) -> Void) -> ListenerRegistration

    /// Live view of every order across the fleet, sorted newest-scheduled first.
    /// Used by the supervisor's Orders tab so seed/wipe and new state pushes
    /// reflect without a manual pull-to-refresh.
    func listenAllOrders(_ onUpdate: @escaping ([Order]) -> Void) -> ListenerRegistration

    func fetchAllOrders(_ completion: @escaping ([Order]) -> Void)

    /// Atomically marks `order.status = inProgress`, sets `startedAt`,
    /// and writes `equipment.currentOrderId = order.id`.
    /// Does NOT touch `equipment.state` — the magnets are still owned by
    /// the worker via `EquipmentRepository.updateState`.
    func startOrder(_ order: Order)

    /// Atomically marks `order.status = done`, sets `completedAt`,
    /// and clears `equipment.currentOrderId`.
    func completeOrder(_ order: Order)
}

final class FirestoreOrderRepository: OrderRepository {

    private let db = Firestore.firestore()

    // MARK: - Listen

    func listenOrders(forEquipment equipmentId: String,
                      onUpdate: @escaping ([Order]) -> Void) -> ListenerRegistration {

        db.collection("orders")
            .whereField("equipmentId", isEqualTo: equipmentId)
            .order(by: "scheduledAt")
            .addSnapshotListener { snapshot, _ in
                let orders = snapshot?.documents.compactMap(Self.decode) ?? []
                onUpdate(orders)
            }
    }

    // MARK: - Listen (all orders)

    func listenAllOrders(_ onUpdate: @escaping ([Order]) -> Void) -> ListenerRegistration {
        db.collection("orders")
            .order(by: "scheduledAt", descending: true)
            .addSnapshotListener { snapshot, _ in
                let orders = snapshot?.documents.compactMap(Self.decode) ?? []
                onUpdate(orders)
            }
    }

    // MARK: - One-shot fetch

    func fetchAllOrders(_ completion: @escaping ([Order]) -> Void) {
        db.collection("orders")
            .order(by: "scheduledAt", descending: true)
            .getDocuments { snapshot, _ in
                completion(snapshot?.documents.compactMap(Self.decode) ?? [])
            }
    }

    // MARK: - Mutations

    func startOrder(_ order: Order) {

        let orderRef     = db.collection("orders").document(order.id)
        let equipmentRef = db.collection("equipment").document(order.equipmentId)

        let batch = db.batch()
        batch.updateData([
            "status":    OrderStatus.inProgress.rawValue,
            "startedAt": FieldValue.serverTimestamp()
        ], forDocument: orderRef)
        batch.updateData([
            "currentOrderId": order.id
        ], forDocument: equipmentRef)

        batch.commit { if let e = $0 { print("❌ startOrder:", e.localizedDescription) } }
    }

    func completeOrder(_ order: Order) {

        let orderRef     = db.collection("orders").document(order.id)
        let equipmentRef = db.collection("equipment").document(order.equipmentId)

        let batch = db.batch()
        batch.updateData([
            "status":      OrderStatus.done.rawValue,
            "completedAt": FieldValue.serverTimestamp()
        ], forDocument: orderRef)
        batch.updateData([
            "currentOrderId": FieldValue.delete()
        ], forDocument: equipmentRef)

        batch.commit { if let e = $0 { print("❌ completeOrder:", e.localizedDescription) } }
    }

    // MARK: - Decoding

    private static func decode(_ doc: QueryDocumentSnapshot) -> Order? {
        guard
            let equipmentId = doc["equipmentId"] as? String,
            let productCode = doc["productCode"] as? String,
            let quantity    = doc["quantity"]    as? Int,
            let scheduledTs = doc["scheduledAt"] as? Timestamp,
            let statusRaw   = doc["status"]      as? String,
            let status      = OrderStatus(rawValue: statusRaw)
        else { return nil }

        return Order(
            id: doc.documentID,
            equipmentId: equipmentId,
            productCode: productCode,
            quantity: quantity,
            scheduledAt: scheduledTs.dateValue(),
            startedAt:   (doc["startedAt"]   as? Timestamp)?.dateValue(),
            completedAt: (doc["completedAt"] as? Timestamp)?.dateValue(),
            status: status
        )
    }
}
