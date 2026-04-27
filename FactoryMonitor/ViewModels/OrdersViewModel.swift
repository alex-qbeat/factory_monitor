//
//  OrdersViewModel.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import Combine
import FirebaseFirestore
import Foundation

@MainActor
final class OrdersViewModel: ObservableObject {

    @Published var orders: [Order] = []
    @Published var equipmentNames: [String: String] = [:]

    @Published var selectedOrder: Order?
    @Published var timeline: [EquipmentEvent] = []
    @Published var isLoadingTimeline = false

    private let orderRepo:     any OrderRepository
    private let equipmentRepo: any EquipmentRepository
    private let historyRepo:   any HistoryRepository

    private var ordersListener: ListenerRegistration?

    init(
        orderRepo:     any OrderRepository     = FirestoreOrderRepository(),
        equipmentRepo: any EquipmentRepository = FirestoreEquipmentRepository(),
        historyRepo:   any HistoryRepository   = FirestoreHistoryRepository()
    ) {
        self.orderRepo     = orderRepo
        self.equipmentRepo = equipmentRepo
        self.historyRepo   = historyRepo
    }

    // MARK: - Live orders

    /// Subscribes to a live view of all orders. Seed/wipe and any other
    /// mutation reflects immediately, no pull-to-refresh required.
    func startListening() {

        ordersListener?.remove()
        ordersListener = orderRepo.listenAllOrders { [weak self] orders in
            Task { @MainActor in
                self?.orders = orders
            }
        }

        // Equipment names rarely change — fetch once per appear.
        equipmentRepo.fetchEquipment { [weak self] eq in
            Task { @MainActor in
                self?.equipmentNames = Dictionary(
                    uniqueKeysWithValues: eq.map { ($0.id, $0.name) }
                )
            }
        }
    }

    func stopListening() {
        ordersListener?.remove()
        ordersListener = nil
    }

    func loadTimeline(for order: Order) async {

        selectedOrder = order
        isLoadingTimeline = true
        defer { isLoadingTimeline = false }

        timeline = await withCheckedContinuation { c in
            historyRepo.fetchHistory(forOrder: order.id) { c.resume(returning: $0) }
        }
    }

    // MARK: - Metrics

    /// Treats the timeline as a step-function of state.
    /// The duration spent in `events[i].state` is `events[i+1].timestamp - events[i].timestamp`.
    /// The interval after the last event is open-ended and not counted.
    /// `redTransitions` counts how many times the equipment entered the red state during the order.
    func metrics() -> Metrics {

        guard timeline.count >= 2 else {
            return Metrics(red: 0, yellow: 0, green: 0, redTransitions: 0)
        }

        var totals: [EquipmentState: TimeInterval] = [.red: 0, .yellow: 0, .green: 0]
        var redTransitions = 0

        for i in 0..<(timeline.count - 1) {
            let cur  = timeline[i]
            let next = timeline[i + 1]
            let dt   = next.timestamp.timeIntervalSince(cur.timestamp)
            totals[cur.state, default: 0] += max(0, dt)
        }

        for i in 1..<timeline.count where timeline[i].state == .red {
            redTransitions += 1
        }

        return Metrics(
            red:    totals[.red]    ?? 0,
            yellow: totals[.yellow] ?? 0,
            green:  totals[.green]  ?? 0,
            redTransitions: redTransitions
        )
    }

    struct Metrics {
        let red: TimeInterval
        let yellow: TimeInterval
        let green: TimeInterval
        let redTransitions: Int

        var total: TimeInterval { red + yellow + green }
        var redShare:    Double { total > 0 ? red    / total : 0 }
        var yellowShare: Double { total > 0 ? yellow / total : 0 }
        var greenShare:  Double { total > 0 ? green  / total : 0 }
    }
}
