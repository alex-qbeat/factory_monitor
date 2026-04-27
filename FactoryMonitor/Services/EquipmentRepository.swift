//
//  EquipmentRepository.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import FirebaseFirestore

protocol EquipmentRepository {
    func listenEquipment(_ onUpdate: @escaping ([Equipment]) -> Void) -> ListenerRegistration
    func fetchEquipment(_ completion: @escaping ([Equipment]) -> Void)

    /// Atomically updates `equipment.state` and appends a new event under
    /// `equipment/{id}/history`. The history event is pinned with the
    /// equipment's `currentOrderId` *as read inside the same transaction*,
    /// which is the foundation of state↔order correlation.
    func updateState(equipmentId: String, state: EquipmentState)
}

final class FirestoreEquipmentRepository: EquipmentRepository {

    private let db = Firestore.firestore()

    // MARK: - Listen

    func listenEquipment(_ onUpdate: @escaping ([Equipment]) -> Void) -> ListenerRegistration {
        db.collection("equipment")
            .addSnapshotListener { snapshot, _ in
                let items = snapshot?.documents.compactMap(Self.decode) ?? []
                onUpdate(items)
            }
    }

    // MARK: - One-shot fetch

    func fetchEquipment(_ completion: @escaping ([Equipment]) -> Void) {
        db.collection("equipment").getDocuments { snapshot, _ in
            completion(snapshot?.documents.compactMap(Self.decode) ?? [])
        }
    }

    // MARK: - Update state (transactional)

    func updateState(equipmentId: String, state: EquipmentState) {

        let equipmentRef = db.collection("equipment").document(equipmentId)
        let historyRef   = equipmentRef.collection("history").document()

        db.runTransaction({ txn, errorPointer -> Any? in

            let snap: DocumentSnapshot
            do {
                snap = try txn.getDocument(equipmentRef)
            } catch let e as NSError {
                errorPointer?.pointee = e
                return nil
            }

            let currentOrderId = snap["currentOrderId"] as? String

            txn.updateData(["state": state.rawValue], forDocument: equipmentRef)

            var historyData: [String: Any] = [
                "state":     state.rawValue,
                "timestamp": FieldValue.serverTimestamp()
            ]
            if let currentOrderId {
                historyData["orderId"] = currentOrderId
            }
            txn.setData(historyData, forDocument: historyRef)

            return nil
        }) { _, error in
            if let error {
                print("❌ updateState transaction:", error.localizedDescription)
            }
        }
    }

    // MARK: - Decoding

    private static func decode(_ doc: QueryDocumentSnapshot) -> Equipment? {
        guard
            let name     = doc["name"] as? String,
            let stateRaw = doc["state"] as? String,
            let state    = EquipmentState(rawValue: stateRaw)
        else { return nil }

        return Equipment(
            id: doc.documentID,
            name: name,
            state: state,
            currentOrderId: doc["currentOrderId"] as? String
        )
    }
}
