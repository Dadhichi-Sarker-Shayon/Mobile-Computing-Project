//
//  Roommate.swift
//  ChoreBoard
//

import Foundation
import FirebaseFirestore

nonisolated struct Roommate: Identifiable, Codable {
    @DocumentID var id: String?
    var name: String
    var userId: String = ""
    var categoryPercentages: [String: Double]? = nil

    func percentage(for category: BillCategory) -> Double? {
        guard let value = categoryPercentages?[category.rawValue], value > 0 else {
            return nil
        }
        return value
    }
}
