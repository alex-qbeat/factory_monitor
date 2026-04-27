//
//  SupervisorView.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import SwiftUI

struct SupervisorView: View {
    var body: some View {
        TabView {

            NavigationStack {
                EquipmentListView(isEditable: false)
                    .navigationTitle("Live")
            }
            .tabItem { Label("Live", systemImage: "bolt.fill") }

            NavigationStack {
                HistoryView()
                    .navigationTitle("History")
            }
            .tabItem { Label("History", systemImage: "clock") }

            OrdersView()
                .tabItem { Label("Orders", systemImage: "shippingbox") }
        }
    }
}

#Preview {
    SupervisorView()
}
