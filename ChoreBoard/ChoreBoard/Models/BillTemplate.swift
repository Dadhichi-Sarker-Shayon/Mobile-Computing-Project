//
//  BillTemplate.swift
//  ChoreBoard
//

import Foundation

nonisolated struct BillTemplate: Codable, Identifiable {
    let id: Int
    var title: String
    var category: BillCategory
    var typicalAmount: Double? = nil
    var dueDay: Int? = nil
    var isCustom: Bool? = nil
}
