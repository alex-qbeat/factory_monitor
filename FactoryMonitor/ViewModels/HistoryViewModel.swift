//
//  HistoryViewModel.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import Combine
import Foundation

@MainActor
final class HistoryViewModel: ObservableObject {

    @Published var events: [EquipmentEvent] = []
    @Published var equipmentNames: [String: String] = [:]
    @Published var orderLookup: [String: Order] = [:]
    @Published var lastUpdated: Date?
    @Published var isLoading = false

    private let historyRepo:   any HistoryRepository
    private let equipmentRepo: any EquipmentRepository
    private let orderRepo:     any OrderRepository

    init(
        historyRepo:   any HistoryRepository   = FirestoreHistoryRepository(),
        equipmentRepo: any EquipmentRepository = FirestoreEquipmentRepository(),
        orderRepo:     any OrderRepository     = FirestoreOrderRepository()
    ) {
        self.historyRepo   = historyRepo
        self.equipmentRepo = equipmentRepo
        self.orderRepo     = orderRepo
    }

    func reload() async {

        isLoading = true
        defer { isLoading = false }

        // Sequential awaits keep the continuation closures inside this
        // @MainActor method's own task, so reads of `historyRepo` /
        // `equipmentRepo` / `orderRepo` (MainActor-isolated properties)
        // are valid. `async let` would run them in child tasks that don't
        // inherit the actor, which is what previously triggered the
        // "main actor-isolated property" error.
        let h: [EquipmentEvent] = await withCheckedContinuation { c in
            historyRepo.fetchHistory { c.resume(returning: $0) }
        }
        let eq: [Equipment] = await withCheckedContinuation { c in
            equipmentRepo.fetchEquipment { c.resume(returning: $0) }
        }
        let ord: [Order] = await withCheckedContinuation { c in
            orderRepo.fetchAllOrders { c.resume(returning: $0) }
        }

        events = h
        equipmentNames = Dictionary(uniqueKeysWithValues: eq.map { ($0.id, $0.name) })
        orderLookup    = Dictionary(uniqueKeysWithValues: ord.map { ($0.id, $0) })
        lastUpdated    = Date()
    }
}
