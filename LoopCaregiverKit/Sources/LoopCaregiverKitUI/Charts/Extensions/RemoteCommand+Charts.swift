//
//  RemoteCommand+Charts.swift
//  LoopCaregiver
//
//  Created by Bill Gestrich on 8/6/23.
//

import Foundation
import HealthKit
import LoopCaregiverKit
import LoopKit

extension RemoteCommand {
    func graphItem(egvValues: [GraphItem], displayUnit: LoopUnit) -> GraphItem? {
        let treatmentDate = treatmentDate()
        let relativeEgvValue = interpolateEGVValue(egvs: egvValues, atDate: treatmentDate)

        switch status.state {
        case .error:
            switch self.action {
            case .bolusEntry(let bolusEntry):
                return GraphItem(
                    type: .bolus(
                        bolusEntry.amountInUnits
                    ),
                    displayTime: treatmentDate,
                    quantity: LoopQuantity(unit: displayUnit, doubleValue: relativeEgvValue),
                    displayUnit: displayUnit,
                    graphItemState: toGraphItemState()
                )
            case .carbsEntry(let carbEntry):
                return GraphItem(
                    type: .carb(Int(carbEntry.amountInGrams)),
                    displayTime: treatmentDate,
                    quantity: LoopQuantity(unit: displayUnit, doubleValue: relativeEgvValue),
                    displayUnit: displayUnit,
                    graphItemState: toGraphItemState()
                )
            default:
                return nil // Not graphing other types yet.
                // return GraphItem(type: .command(self), displayTime: createdDate, quantity: LoopQuantity(unit: displayUnit, doubleValue: relativeEgvValue), displayUnit: displayUnit, graphItemState: toGraphItemState())
            }
        default:
            return nil
        }
    }

    func toGraphItemState() -> GraphItemState {
        switch self.status.state {
        case .success:
            return .success
        case .pending:
            return .pending
        case .error(let error):
            return .error(error)
        case .inProgress:
            // TODO: Add a pending state?
            return .pending
        }
    }

    func treatmentDate() -> Date {
        switch action {
        case .carbsEntry(let carbAction):
            return carbAction.startDate ?? createdDate
        default:
            return createdDate
        }
    }
}
