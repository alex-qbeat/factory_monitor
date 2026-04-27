//
//  Order.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import Foundation

struct Order: Identifiable, Hashable {
    let id: String
    let equipmentId: String
    let productCode: String
    let quantity: Int
    let scheduledAt: Date
    let startedAt: Date?
    let completedAt: Date?
    let status: OrderStatus
}

enum OrderStatus: String, CaseIterable {
    case scheduled
    case inProgress = "in_progress"
    case done
}

extension OrderStatus {
    var label: String {
        switch self {
        case .scheduled:  return "Scheduled"
        case .inProgress: return "In progress"
        case .done:       return "Done"
        }
    }
}
