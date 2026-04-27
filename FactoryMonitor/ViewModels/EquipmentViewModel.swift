//
//  EquipmentViewModel.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import Combine
import FirebaseFirestore

@MainActor
final class EquipmentViewModel: ObservableObject {

    @Published var equipment: [Equipment] = []

    private let repo: any EquipmentRepository
    private var listener: ListenerRegistration?

    init(repo: any EquipmentRepository = FirestoreEquipmentRepository()) {
        self.repo = repo
    }

    func start() {
        listener?.remove()
        listener = repo.listenEquipment { [weak self] items in
            Task { @MainActor in
                self?.equipment = items
            }
        }
    }

    func stop() {
        listener?.remove()
        listener = nil
    }

    func updateState(id: String, state: EquipmentState) {

        // optimistic UI update
        if let index = equipment.firstIndex(where: { $0.id == id }) {
            equipment[index] = Equipment(
                id: equipment[index].id,
                name: equipment[index].name,
                state: state,
                currentOrderId: equipment[index].currentOrderId
            )
        }

        repo.updateState(equipmentId: id, state: state)
    }
}
