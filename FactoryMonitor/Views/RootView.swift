//
//  RootView.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import SwiftUI

struct RootView: View {

    @StateObject var appState = AppState()

    var body: some View {

        VStack {

            HStack {
                Picker("Role", selection: $appState.role) {
                    Text("Worker").tag(UserRole.worker)
                    Text("Supervisor").tag(UserRole.supervisor)
                }
                .pickerStyle(.segmented)

                #if DEBUG
                Menu {
                    Button {
                        Task { await DevSeedService().seedSampleData() }
                    } label: {
                        Label("Seed sample data", systemImage: "tray.and.arrow.down")
                    }
                    Button(role: .destructive) {
                        Task { await DevSeedService().wipeSampleOrders() }
                    } label: {
                        Label("Wipe sample orders", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "wrench.and.screwdriver")
                        .imageScale(.large)
                        .padding(.leading, 8)
                }
                #endif
            }
            .padding()

            switch appState.role {
            case .worker:
                WorkerView()

            case .supervisor:
                SupervisorView()
            }
        }
        .environmentObject(appState)
    }
}

#Preview {
    RootView()
}
