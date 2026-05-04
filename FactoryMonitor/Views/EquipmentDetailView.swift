//
//  EquipmentDetailView.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import SwiftUI

struct EquipmentDetailView: View {

    let equipment: Equipment

    @StateObject private var orderVM: OrderQueueViewModel
    @StateObject private var equipmentVM: EquipmentViewModel

    init(
        equipment: Equipment,
        orderVM: @escaping @MainActor () -> OrderQueueViewModel = { OrderQueueViewModel() },
        equipmentVM: @escaping @MainActor () -> EquipmentViewModel = { EquipmentViewModel() }
    ) {
        self.equipment = equipment
        _orderVM = StateObject(wrappedValue: orderVM())
        _equipmentVM = StateObject(wrappedValue: equipmentVM())
    }

    var body: some View {

        List {

            // MARK: Production state
            Section("Production state") {
                HStack(spacing: 12) {
                    ForEach(EquipmentState.allCases, id: \.self) { state in
                        Button {
                            equipmentVM.updateState(id: equipment.id, state: state)
                        } label: {
                            VStack(spacing: 6) {
                                Circle()
                                    .fill(state.color.opacity(liveEquipment.state == state ? 1.0 : 0.25))
                                    .frame(width: 44, height: 44)
                                    .overlay(Circle().stroke(Color.black.opacity(0.15), lineWidth: 1))
                                Text(state.rawValue.capitalized)
                                    .font(.caption)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }

            // MARK: Current order
            Section("Current order") {
                if let cur = orderVM.current {
                    OrderRow(order: cur)
                    Button(role: .destructive) {
                        orderVM.completeOrder(cur)
                    } label: {
                        Label("Complete order", systemImage: "checkmark.circle.fill")
                    }
                } else {
                    Text("No order in progress")
                        .foregroundStyle(.secondary)
                }
            }

            // MARK: Scheduled queue
            Section("Scheduled") {
                if orderVM.queued.isEmpty {
                    Text("Nothing scheduled")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(orderVM.queued) { order in
                        HStack {
                            OrderRow(order: order)
                            Spacer()
                            Button("Start") {
                                orderVM.startOrder(order)
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(orderVM.current != nil)
                        }
                    }
                }
            }

            // MARK: Recently completed
            if !orderVM.completed.isEmpty {
                Section("Recently completed") {
                    ForEach(orderVM.completed.prefix(5)) { order in
                        OrderRow(order: order)
                    }
                }
            }
        }
        .navigationTitle(equipment.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            orderVM.subscribe(equipmentId: equipment.id)
            equipmentVM.start()
        }
        .onDisappear {
            orderVM.unsubscribe()
            equipmentVM.stop()
        }
    }

    /// Live state for *this* equipment, falling back to the snapshot we
    /// were navigated with until the listener delivers its first update.
    private var liveEquipment: Equipment {
        equipmentVM.equipment.first(where: { $0.id == equipment.id }) ?? equipment
    }
}

struct OrderRow: View {

    let order: Order

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(order.productCode).font(.headline)
                Spacer()
                Text(order.status.label)
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.secondary.opacity(0.15))
                    .clipShape(Capsule())
            }
            HStack(spacing: 6) {
                Text("\(order.quantity) pcs")
                Text("·")
                Text(order.scheduledAt.formatted(date: .abbreviated, time: .shortened))
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}
