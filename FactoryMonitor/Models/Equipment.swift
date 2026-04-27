//
//  Equipment.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import Foundation
import SwiftUI

struct Equipment: Identifiable, Hashable {
    let id: String
    let name: String
    let state: EquipmentState
    let currentOrderId: String?
}

enum EquipmentState: String, CaseIterable {
    case red
    case yellow
    case green
}

extension EquipmentState {
    var color: Color {
        switch self {
        case .red: return .red
        case .yellow: return .yellow
        case .green: return .green
        }
    }

    var shortLabel: String {
        rawValue.prefix(1).uppercased()
    }
}
