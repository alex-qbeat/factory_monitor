//
//  HistoryView.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import SwiftUI

struct HistoryView: View {

    @StateObject private var vm: HistoryViewModel
    @State private var hasLoaded = false
    
    init(_ viewModel: @escaping @MainActor () -> HistoryViewModel = { HistoryViewModel() }) {
        _vm = StateObject(wrappedValue: viewModel())
    }

    var body: some View {

        List {
            Section {
                if vm.events.isEmpty && !vm.isLoading {
                    Text("No history yet.")
                        .foregroundStyle(.secondary)
                }
                ForEach(vm.events) { event in
                    row(for: event)
                }
            } header: {
                HStack {
                    if let lu = vm.lastUpdated {
                        Text("Last updated \(lu.formatted(date: .omitted, time: .standard))")
                    } else {
                        Text("Pull to refresh")
                    }
                    Spacer()
                    Image(systemName: "arrow.clockwise")
                }
                .font(.caption)
                .foregroundColor(.gray)
            }
        }
        .refreshable { await vm.reload() }
        .task {
            if !hasLoaded {
                hasLoaded = true
                await vm.reload()
            }
        }
    }

    private func row(for event: EquipmentEvent) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(event.state.color)
                .frame(width: 14, height: 14)
                .overlay(
                    Circle().stroke(Color.black.opacity(0.15), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(vm.equipmentNames[event.equipmentId] ?? event.equipmentId)
                Text(event.timestamp.formatted())
                    .font(.caption)
                    .foregroundColor(.gray)
                if let oid = event.orderId {
                    let label = vm.orderLookup[oid]?.productCode ?? oid
                    Text("Order: \(label)")
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.secondary.opacity(0.15))
                        .clipShape(Capsule())
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

#Preview {
    HistoryView {
        HistoryViewModel()
    }
}
