//
//  WorkerView.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import SwiftUI

struct WorkerView: View {

    var body: some View {
        NavigationStack {
            EquipmentListView(isEditable: true)
                .navigationTitle("Equipment")
        }
    }
}

#Preview {
    WorkerView()
}
