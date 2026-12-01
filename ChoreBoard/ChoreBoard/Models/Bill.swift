//
//  Bill.swift
//  ChoreBoard
//

import Foundation
import SwiftUI
import FirebaseFirestore

nonisolated struct BillCategory: RawRepresentable, Codable, Hashable, Identifiable {
    let rawValue: String
    var id: String { rawValue }

    init(rawValue: String) { self.rawValue = rawValue }

    init(from decoder: Decoder) throws {
        self.rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    static let electricity = BillCategory(rawValue: "Electricity")
    static let gas = BillCategory(rawValue: "Gas")
    static let water = BillCategory(rawValue: "Water")
    static let internet = BillCategory(rawValue: "Internet")
    static let rent = BillCategory(rawValue: "Rent")
    static let groceries = BillCategory(rawValue: "Groceries")
    static let other = BillCategory(rawValue: "Other")

    static let allCases: [BillCategory] = [
        .electricity, .gas, .water, .internet, .rent, .groceries, .other
    ]

    var icon: String {
        switch self {
        case .electricity: return "bolt.fill"
        case .gas: return "flame.fill"
        case .water: return "drop.fill"
        case .internet: return "wifi"
        case .rent: return "house.fill"
        case .groceries: return "cart.fill"
        case .other: return "doc.text.fill"
        default: return "tag.fill"
        }
    }

    var color: Color {
        switch self {
        case .electricity: return .yellow
        case .gas: return .orange
        case .water: return .blue
        case .internet: return .purple
        case .rent: return .brown
        case .groceries: return .green
        case .other: return .gray
        default: return .teal
        }
    }
}

nonisolated struct Bill: Identifiable, Codable {
    @DocumentID var id: String?
    var title: String
    var category: BillCategory
    var amount: Double
    var paidBy: String
    var splitAmong: [String]
    var date: Date
    var isSettled: Bool = false
    var payments: [String: Double]? = nil
    var userId: String = ""
    var splitPercentages: [String: Double]? = nil
    var splitEqually: Bool? = nil

    var usesPercentageSplit: Bool {
        guard splitEqually != true, let splitPercentages else { return false }
        return splitAmong.contains { (splitPercentages[$0] ?? 0) > 0 }
    }

    var sharePerPerson: Double { splitAmong.isEmpty ? 0 : amount / Double(splitAmong.count) }

    func share(for name: String) -> Double {
        guard splitAmong.contains(name) else { return 0 }
        if splitEqually != true, let splitPercentages {
            let totalWeight = splitAmong.reduce(0.0) { $0 + max(0, splitPercentages[$1] ?? 0) }
            if totalWeight > 0 { return amount * (max(0, splitPercentages[name] ?? 0) / totalWeight) }
        }
        return sharePerPerson
    }

    func percentage(for name: String) -> Double {
        guard splitAmong.contains(name) else { return 0 }
        if splitEqually != true, let splitPercentages {
            let totalWeight = splitAmong.reduce(0.0) { $0 + max(0, splitPercentages[$1] ?? 0) }
            if totalWeight > 0 { return (max(0, splitPercentages[name] ?? 0) / totalWeight) * 100 }
        }
        return splitAmong.isEmpty ? 0 : 100.0 / Double(splitAmong.count)
    }

    func paidAmount(for name: String) -> Double {
        guard splitAmong.contains(name) else { return 0 }
        let memberShare = share(for: name)
        if isSettled || name == paidBy { return memberShare }
        return min(memberShare, max(0, payments?[name] ?? 0))
    }

    func netPaid(by name: String) -> Double {
        if paidBy == name {
            let reimbursed = splitAmong.filter { $0 != name }.reduce(0) { $0 + paidAmount(for: $1) }
            return amount - reimbursed
        }
        return splitAmong.contains(name) ? paidAmount(for: name) : 0
    }

    func remaining(for name: String) -> Double {
        guard splitAmong.contains(name), !isSettled, name != paidBy else { return 0 }
        return max(0, share(for: name) - paidAmount(for: name))
    }

    var amountLeft: Double { isSettled ? 0 : splitAmong.reduce(0) { $0 + remaining(for: $1) } }

    var progress: Double {
        guard amount > 0 else { return isSettled ? 1 : 0 }
        return min(1, max(0, (amount - amountLeft) / amount))
    }

    func filtered(toRoommates validNames: Set<String>) -> Bill {
        var copy = self
        var seen = Set<String>()
        copy.splitAmong = splitAmong.filter { validNames.contains($0) && seen.insert($0).inserted }
        copy.payments = payments?.filter { validNames.contains($0.key) }
        copy.splitPercentages = splitPercentages?.filter { validNames.contains($0.key) }
        return copy
    }
}

struct DebtTransfer: Identifiable {
    var id: String { "\(from)->\(to)" }
    let from: String
    let to: String
    let amount: Double

    static func calculate(names: [String], balance: (String) -> Double) -> [DebtTransfer] {
        var debtors = names.compactMap { n -> (String, Double)? in let b = balance(n); return b < -0.01 ? (n, -b) : nil }
            .sorted { $0.1 > $1.1 }
        var creditors = names.compactMap { n -> (String, Double)? in let b = balance(n); return b > 0.01 ? (n, b) : nil }
            .sorted { $0.1 > $1.1 }
        var result: [DebtTransfer] = []
        var d = 0, c = 0
        while d < debtors.count && c < creditors.count {
            let pay = min(debtors[d].1, creditors[c].1)
            if pay >= 0.01 { result.append(DebtTransfer(from: debtors[d].0, to: creditors[c].0, amount: pay)) }
            debtors[d].1 -= pay; creditors[c].1 -= pay
            if debtors[d].1 < 0.01 { d += 1 }
            if creditors[c].1 < 0.01 { c += 1 }
        }
        return result
    }
}

nonisolated func taka(_ value: Double) -> String { "৳" + String(format: "%.2f", value) }

nonisolated func formatPercent(_ value: Double) -> String {
    abs(value.rounded() - value) < 0.05 ? "\(Int(value.rounded()))" : String(format: "%.1f", value)
}

nonisolated func parseAmount(_ text: String) -> Double? {
    let raw = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if let value = Double(raw), value > 0 { return value }
    if raw.contains(",") && !raw.contains(".") {
        let parts = raw.split(separator: ",", omittingEmptySubsequences: false)
        if parts.count == 2 && parts[1].count <= 2, let value = Double("\(parts[0]).\(parts[1])"), value > 0 {
            return value
        }
    }
    guard let value = Double(raw.replacingOccurrences(of: ",", with: "")), value > 0 else { return nil }
    return value
}
