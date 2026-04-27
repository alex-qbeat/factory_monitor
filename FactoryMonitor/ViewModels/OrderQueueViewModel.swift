//
//  OrderQueueViewModel.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import Combine
import FirebaseFirestore

@MainActor
final class OrderQueueViewModel: ObservableObject {

    @Published var orders: [Order] = []

    private let repo: any OrderRepository
    private var listener: ListenerRegistration?

    init(repo: any OrderRepository = FirestoreOrderRepository()) {
        self.repo = repo
    }

    func subscribe(equipmentId: String) {
        listener?.remove()
        listener = repo.listenOrders(forEquipment: equipmentId) { [weak self] orders in
            Task { @MainActor in
                self?.orders = orders
            }
        }
    }

    func unsubscribe() {
        listener?.remove()
        listener = nil
    }

    // MARK: - Buckets

    var current: Order? {
        orders.first(where: { $0.status == .inProgress })
    }

    var queued: [Order] {
        orders
            .filter { $0.status == .scheduled }
            .sorted { $0.scheduledAt < $1.scheduledAt }
    }

    var completed: [Order] {
        orders
            .filter { $0.status == .done }
            .sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }

    // MARK: - Actions

    func startOrder(_ order: Order) {
        repo.startOrder(order)
    }

    func completeOrder(_ order: Order) {
        repo.completeOrder(order)
    }
}
