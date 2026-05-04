//
//  EquipmentListView.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import SwiftUI

struct EquipmentListView: View {
    @StateObject private var vm: EquipmentViewModel
    let isEditable: Bool
    
    init(isEditable: Bool,
        _ viewModel: @escaping @MainActor () -> EquipmentViewModel = { EquipmentViewModel() }) {
        self.isEditable = isEditable
        _vm = StateObject(wrappedValue: viewModel())
    }

    var body: some View {

        List(vm.equipment) { item in
            if isEditable {
                NavigationLink {
                    EquipmentDetailView(equipment: item)
                } label: {
                    row(for: item)
                }
            } else {
                row(for: item)
            }
        }
        .overlay {
            if vm.equipment.isEmpty {
                ContentUnavailableView(
                    "No equipment",
                    systemImage: "gearshape.2",
                    description: Text("Seed the `equipment` collection in Firestore.")
                )
            }
        }
        .onAppear { vm.start() }
        .onDisappear { vm.stop() }
    }

    @ViewBuilder
    private func row(for item: Equipment) -> some View {

        HStack(spacing: 12) {

            Circle()
                .fill(item.state.color)
                .frame(width: 14, height: 14)
                .overlay(
                    Circle().stroke(Color.black.opacity(0.15), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                Text(item.state.rawValue.uppercased())
                    .font(.caption)
                    .foregroundColor(item.state.color)
                Text(item.currentOrderId.map { "Now: \($0)" } ?? "Idle")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if isEditable {
                HStack(spacing: 8) {
                    ForEach(EquipmentState.allCases, id: \.self) { state in
                        Button {
                            vm.updateState(id: item.id, state: state)
                        } label: {
                            Text(state.shortLabel)
                                .font(.headline)
                                .frame(width: 32, height: 32)
                                .background(
                                    Circle()
                                        .fill(state.color.opacity(item.state == state ? 1.0 : 0.25))
                                )
                                .foregroundColor(item.state == state ? .white : .primary)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
