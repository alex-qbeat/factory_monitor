//
//  AppState.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import Combine

@MainActor
class AppState: ObservableObject {
    @Published var role: UserRole = .worker
}
