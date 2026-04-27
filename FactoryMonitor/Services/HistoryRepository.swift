//
//  HistoryRepository.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import FirebaseFirestore

protocol HistoryRepository {
    /// All state-change events across all equipment, newest first.
    func fetchHistory(_ completion: @escaping ([EquipmentEvent]) -> Void)

    /// State-change events that were pinned to the given order, oldest first
    /// (chronological — convenient for timeline rendering).
    func fetchHistory(forOrder orderId: String,
                      completion: @escaping ([EquipmentEvent]) -> Void)
}

final class FirestoreHistoryRepository: HistoryRepository {

    private let db = Firestore.firestore()

    func fetchHistory(_ completion: @escaping ([EquipmentEvent]) -> Void) {

        db.collectionGroup("history").getDocuments { snapshot, error in

            if let error {
                print("❌ fetchHistory:", error.localizedDescription)
                completion([])
                return
            }

            let events = (snapshot?.documents.compactMap(Self.decode) ?? [])
                .sorted { $0.timestamp > $1.timestamp }

            completion(events)
        }
    }

    func fetchHistory(forOrder orderId: String,
                      completion: @escaping ([EquipmentEvent]) -> Void) {

        db.collectionGroup("history")
            .whereField("orderId", isEqualTo: orderId)
            .getDocuments { snapshot, error in

                if let error {
                    print("❌ fetchHistory(forOrder):", error.localizedDescription)
                    completion([])
                    return
                }

                let events = (snapshot?.documents.compactMap(Self.decode) ?? [])
                    .sorted { $0.timestamp < $1.timestamp }

                completion(events)
            }
    }

    private static func decode(_ doc: QueryDocumentSnapshot) -> EquipmentEvent? {
        guard
            let equipmentId = doc.reference.parent.parent?.documentID,
            let stateRaw    = doc["state"] as? String,
            let state       = EquipmentState(rawValue: stateRaw),
            let ts          = doc["timestamp"] as? Timestamp
        else { return nil }

        return EquipmentEvent(
            id: doc.documentID,
            equipmentId: equipmentId,
            state: state,
            timestamp: ts.dateValue(),
            orderId: doc["orderId"] as? String
        )
    }
}
