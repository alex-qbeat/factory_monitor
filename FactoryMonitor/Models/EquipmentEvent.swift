//
//  EquipmentEvent.swift
//  FactoryMonitor
//
//  Created by Qbeat on 27.04.2026.
//

import Foundation

struct EquipmentEvent: Identifiable, Hashable {
    let id: String
    let equipmentId: String
    let state: EquipmentState
    let timestamp: Date
    /// The order that was active on the equipment at the moment of this state change.
    /// Denormalised at write time so correlation is stable even if the order is later reassigned.
    let orderId: String?
}
