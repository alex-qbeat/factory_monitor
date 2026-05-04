//
//  OrdersView.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import SwiftUI

struct OrdersView: View {

    @StateObject private var vm: OrdersViewModel
    
    init(_ viewModel: @escaping @MainActor () -> OrdersViewModel = { OrdersViewModel() }) {
        _vm = StateObject(wrappedValue: viewModel())
    }

    var body: some View {

        NavigationStack {

            List {
                if vm.orders.isEmpty {
                    Section {
                        Text("No orders found.")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section("Orders") {
                        ForEach(vm.orders) { order in
                            NavigationLink {
                                OrderTimelineView(
                                    order: order,
                                    equipmentName: vm.equipmentNames[order.equipmentId] ?? order.equipmentId
                                )
                            } label: {
                                orderRow(order)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Orders")
            .onAppear  { vm.startListening() }
            .onDisappear { vm.stopListening() }
        }
    }

    private func orderRow(_ order: Order) -> some View {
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
            Text("\(vm.equipmentNames[order.equipmentId] ?? order.equipmentId) · \(order.quantity) pcs")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(order.scheduledAt.formatted())
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

struct OrderTimelineView: View {

    let order: Order
    let equipmentName: String

    @StateObject private var vm: OrdersViewModel
    @State private var hasLoaded = false

    init(
        order: Order,
        equipmentName: String,
        vm: @escaping @MainActor () -> OrdersViewModel = { OrdersViewModel() }
    ) {
        self.order = order
        self.equipmentName = equipmentName
        _vm = StateObject(wrappedValue: vm())
    }

    var body: some View {

        List {

            Section("Order") {
                LabeledContent("Product",   value: order.productCode)
                LabeledContent("Equipment", value: equipmentName)
                LabeledContent("Quantity",  value: "\(order.quantity)")
                LabeledContent("Status",    value: order.status.label)
                if let s = order.startedAt {
                    LabeledContent("Started",   value: s.formatted())
                }
                if let c = order.completedAt {
                    LabeledContent("Completed", value: c.formatted())
                }
            }

            if vm.timeline.count >= 2 {
                Section("State distribution") {
                    let m = vm.metrics()
                    metricRow(label: "🟢 Green",  share: m.greenShare,  duration: m.green)
                    metricRow(label: "🟡 Yellow", share: m.yellowShare, duration: m.yellow)
                    metricRow(label: "🔴 Red",    share: m.redShare,    duration: m.red)
                    LabeledContent("Red transitions", value: "\(m.redTransitions)")
                }
            }

            Section("Timeline") {
                if vm.timeline.isEmpty && !vm.isLoadingTimeline {
                    Text("No state changes recorded for this order.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(vm.timeline) { event in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(event.state.color)
                                .frame(width: 14, height: 14)
                                .overlay(Circle().stroke(Color.black.opacity(0.15), lineWidth: 1))
                            VStack(alignment: .leading) {
                                Text(event.state.rawValue.uppercased())
                                    .font(.caption)
                                    .foregroundStyle(event.state.color)
                                Text(event.timestamp.formatted())
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(order.productCode)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if !hasLoaded {
                hasLoaded = true
                await vm.loadTimeline(for: order)
            }
        }
    }

    private func metricRow(label: String, share: Double, duration: TimeInterval) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text("\(Int(share * 100))%  ·  \(formatted(duration))")
                .foregroundStyle(.secondary)
        }
    }

    private func formatted(_ duration: TimeInterval) -> String {
        let f = DateComponentsFormatter()
        f.allowedUnits = [.hour, .minute, .second]
        f.unitsStyle = .abbreviated
        return f.string(from: duration) ?? "—"
    }
}
