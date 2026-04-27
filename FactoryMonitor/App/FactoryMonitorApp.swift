//
//  FactoryMonitorApp.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import SwiftUI
import FirebaseCore

@main
struct FactoryMonitorApp: App {
    
    init() {
        FirebaseApp.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
