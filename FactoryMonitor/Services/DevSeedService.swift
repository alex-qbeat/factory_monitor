//
//  DevSeedService.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//
//  Debug-only convenience for filling Firestore with predictable demo data.
//  All operations use deterministic document IDs, so re-running them never
//  duplicates anything: existing documents are preserved by `seedSampleData`
//  and the same IDs are removed by `wipeSampleOrders`.
//

#if DEBUG

import FirebaseFirestore
import Foundation

struct DevSeedService {

    private let db = Firestore.firestore()

    // MARK: - Seed specs

    static let equipmentSeed: [(id: String, name: String, state: EquipmentState)] = [
        ("M-01", "Moulder 01",   .green),
        ("M-02", "Moulder 02",   .yellow),
        ("P-01", "Printer 01",   .red),
        ("A-01", "Assembler 01", .green)
    ]

    /// `hourOffset` is added to "now" at seed time, so the demo always has a
    /// mix of past, present and future scheduled orders.
    static let orderSeed: [(id: String,
                            equipmentId: String,
                            productCode: String,
                            quantity: Int,
                            hourOffset: Int)] = [
        ("O-1001", "M-01", "LEGO 75300", 1200,  0),
        ("O-1002", "M-01", "LEGO 21318",  800,  1),
        ("O-1003", "P-01", "LEGO 10497", 1500,  0),
        ("O-1004", "A-01", "LEGO 75192",  300, -2)
    ]

    // MARK: - Seed (idempotent)

    /// Creates any missing equipment / order docs and leaves existing ones
    /// untouched. Safe to call repeatedly — never duplicates, never resets
    /// progress that a worker has already made through the app.
    func seedSampleData() async {
        await seedEquipmentIfMissing()
        await seedOrdersIfMissing()
        print("✅ seedSampleData: done")
    }

    private func seedEquipmentIfMissing() async {
        for spec in Self.equipmentSeed {
            let ref = db.collection("equipment").document(spec.id)
            guard await !exists(ref) else { continue }
            do {
                try await ref.setData([
                    "name":  spec.name,
                    "state": spec.state.rawValue
                ])
            } catch {
                print("❌ seed equipment \(spec.id):", error.localizedDescription)
            }
        }
    }

    private func seedOrdersIfMissing() async {
        let now = Date()
        for spec in Self.orderSeed {
            let ref = db.collection("orders").document(spec.id)
            guard await !exists(ref) else { continue }
            let scheduled = Calendar.current.date(byAdding: .hour,
                                                  value: spec.hourOffset,
                                                  to: now) ?? now
            do {
                try await ref.setData([
                    "equipmentId": spec.equipmentId,
                    "productCode": spec.productCode,
                    "quantity":    spec.quantity,
                    "scheduledAt": Timestamp(date: scheduled),
                    "status":      OrderStatus.scheduled.rawValue
                ])
            } catch {
                print("❌ seed order \(spec.id):", error.localizedDescription)
            }
        }
    }

    // MARK: - Wipe

    /// Deletes the seeded orders and clears `currentOrderId` on any seeded
    /// equipment that was pointing at one of them. Does NOT delete equipment,
    /// does NOT touch history, and does NOT remove orders you created yourself.
    func wipeSampleOrders() async {

        for spec in Self.orderSeed {
            let ref = db.collection("orders").document(spec.id)
            do {
                try await ref.delete()
            } catch {
                print("❌ wipe order \(spec.id):", error.localizedDescription)
            }
        }

        let seedOrderIds = Set(Self.orderSeed.map { $0.id })
        for spec in Self.equipmentSeed {
            let ref = db.collection("equipment").document(spec.id)
            do {
                let snap = try await ref.getDocument()
                if let cur = snap["currentOrderId"] as? String,
                   seedOrderIds.contains(cur) {
                    try await ref.updateData(["currentOrderId": FieldValue.delete()])
                }
            } catch {
                print("❌ clear currentOrderId on \(spec.id):", error.localizedDescription)
            }
        }

        print("✅ wipeSampleOrders: done")
    }

    // MARK: - Helpers

    private func exists(_ ref: DocumentReference) async -> Bool {
        do {
            return try await ref.getDocument().exists
        } catch {
            return false
        }
    }
}

#endif
