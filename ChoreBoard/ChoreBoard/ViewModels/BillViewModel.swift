//
//  BillViewModel.swift
//  ChoreBoard
//

import Foundation
import Combine
import FirebaseFirestore

class BillViewModel: ObservableObject {
    @Published var bills: [Bill] = []
    @Published var roommates: [Roommate] = []

    private var allBills: [Bill] = []
    private let db = Firestore.firestore()
    private var billListener: ListenerRegistration?
    private var roommateListener: ListenerRegistration?
    private var userId = ""

    private let billsCol = "bills"
    private let roommatesCol = "roommates"

    var unsettledBills: [Bill] { bills.filter { !$0.isSettled }.sorted { $0.date > $1.date } }
    var settledBills: [Bill] { bills.filter(\.isSettled).sorted { $0.date > $1.date } }
    var roommateNames: [String] { roommates.map(\.name) }
    var formerRoommateNames: [String] {
        Set(bills.flatMap { [$0.paidBy] + $0.splitAmong }).subtracting(roommateNames).filter { !$0.isEmpty }.sorted()
    }
    var totalUnsettled: Double { unsettledBills.reduce(0) { $0 + $1.amount } }
    var totalAmountLeft: Double { unsettledBills.reduce(0) { $0 + $1.amountLeft } }

    func totalPaid(by name: String, includeSettled: Bool = false) -> Double {
        (includeSettled ? bills : unsettledBills).reduce(0) { $0 + $1.netPaid(by: name) }
    }

    func totalShare(of name: String, includeSettled: Bool = false) -> Double {
        (includeSettled ? bills : unsettledBills).filter { $0.splitAmong.contains(name) }.reduce(0) { $0 + $1.share(for: name) }
    }

    func totalRemainingToPay(by name: String) -> Double {
        unsettledBills.filter { $0.paidBy != name && $0.splitAmong.contains(name) }.reduce(0) { $0 + $1.remaining(for: name) }
    }

    func balance(of name: String) -> Double { totalPaid(by: name) - totalShare(of: name) }

    var settlements: [DebtTransfer] {
        DebtTransfer.calculate(names: roommateNames + formerRoommateNames, balance: balance(of:))
    }

    func categoryPercentages(for category: BillCategory) -> [String: Double]? {
        let pairs = roommates.compactMap { r -> (String, Double)? in
            guard let pct = r.percentage(for: category), pct > 0 else { return nil }
            return (r.name, pct)
        }
        return pairs.isEmpty ? nil : Dictionary(uniqueKeysWithValues: pairs)
    }

    private func resolved(_ raw: Bill, validNames: Set<String>) -> Bill {
        if raw.isSettled { return raw }
        var copy = raw.filtered(toRoommates: validNames)
        if copy.splitEqually != true && copy.splitPercentages == nil,
           let configured = categoryPercentages(for: copy.category) {
            let relevant = configured.filter { copy.splitAmong.contains($0.key) }
            if !relevant.isEmpty { copy.splitPercentages = relevant }
        }
        return copy
    }

    private func refreshBills() {
        let valid = Set(roommateNames)
        bills = allBills.map { resolved($0, validNames: valid) }
    }

    func startListening(userId: String) {
        self.userId = userId; stopListening()
        billListener = db.collection(billsCol).whereField("userId", isEqualTo: userId).addSnapshotListener { snap, _ in
            guard let docs = snap?.documents else { return }
            self.allBills = docs.compactMap { try? $0.data(as: Bill.self) }
            self.refreshBills()
        }
        roommateListener = db.collection(roommatesCol).whereField("userId", isEqualTo: userId).addSnapshotListener { snap, _ in
            guard let docs = snap?.documents else { return }
            self.roommates = docs.compactMap { try? $0.data(as: Roommate.self) }.sorted { $0.name < $1.name }
            self.refreshBills()
        }
    }

    func stopListening() { billListener?.remove(); roommateListener?.remove(); billListener = nil; roommateListener = nil }

    func bill(withId id: String?) -> Bill? { bills.first { $0.id == id } }

    func addBill(title: String, category: BillCategory, amount: Double,
                 paidBy: String, splitAmong: [String], date: Date, splitEqually: Bool = false) {
        let valid = roommateNames.filter { splitAmong.contains($0) }
        guard !valid.isEmpty, roommateNames.contains(paidBy) else { return }
        let ref = db.collection(billsCol).document()
        let bill = Bill(id: ref.documentID, title: title, category: category, amount: amount, paidBy: paidBy,
                        splitAmong: valid, date: date, userId: userId, splitEqually: splitEqually ? true : nil)
        try? ref.setData(from: bill); allBills.append(bill); refreshBills()
    }

    func updateBill(_ bill: Bill) {
        guard let id = bill.id else { return }
        var out = bill
        if !bill.isSettled {
            out = bill.filtered(toRoommates: Set(roommateNames))
            let splitSet = Set(out.splitAmong)
            out.splitAmong = roommateNames.filter { splitSet.contains($0) }
            if out.splitEqually != true { out.splitPercentages = nil }
            let preview = resolved(out, validNames: Set(roommateNames))
            if !preview.splitAmong.isEmpty && preview.splitAmong.allSatisfy({ preview.remaining(for: $0) < 0.01 }) { out.isSettled = true }
        }
        try? db.collection(billsCol).document(id).setData(from: out)
        if let index = allBills.firstIndex(where: { $0.id == id }) { allBills[index] = out }
        refreshBills()
    }

    func toggleSettled(_ bill: Bill) {
        var updated = bill; updated.isSettled.toggle()
        if !updated.isSettled {
            let allFull = updated.splitAmong.filter { $0 != updated.paidBy }.allSatisfy { ($0 == updated.paidBy) || (updated.payments?[$0] ?? 0) >= updated.share(for: $0) - 0.01 }
            if allFull { updated.payments = [:] }
            if updated.splitEqually != true { updated.splitPercentages = nil }
        }
        updateBill(updated)
    }

    func recordPayment(_ bill: Bill, name: String, amount: Double) {
        guard amount > 0, name != bill.paidBy, roommateNames.contains(name), bill.splitAmong.contains(name) else { return }
        var updated = bill; var payments = updated.payments ?? [:]
        payments[name] = min(updated.share(for: name), (payments[name] ?? 0) + amount)
        updated.payments = payments
        if updated.splitAmong.allSatisfy({ updated.remaining(for: $0) < 0.01 }) { updated.isSettled = true }
        updateBill(updated)
    }

    func markAllPaid(_ bill: Bill) {
        var updated = bill; var payments = updated.payments ?? [:]
        for name in updated.splitAmong where name != updated.paidBy { payments[name] = updated.share(for: name) }
        updated.payments = payments; updated.isSettled = true
        updateBill(updated)
    }

    func resetPayments(_ bill: Bill) {
        var updated = bill; updated.payments = [:]; updated.isSettled = false
        if updated.splitEqually != true { updated.splitPercentages = nil }
        updateBill(updated)
    }

    func deleteBill(_ bill: Bill) {
        guard let id = bill.id else { return }
        db.collection(billsCol).document(id).delete()
        allBills.removeAll { $0.id == id }; refreshBills()
    }

    func addRoommate(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !roommateNames.contains(trimmed) else { return }
        let ref = db.collection(roommatesCol).document()
        let roommate = Roommate(id: ref.documentID, name: trimmed, userId: userId)
        try? ref.setData(from: roommate)
        roommates.append(roommate); roommates.sort { $0.name < $1.name }
        refreshBills()
    }

    func updateCategoryPercentages(for category: BillCategory, values: [String: Double]) {
        for index in roommates.indices {
            guard let id = roommates[index].id else { continue }
            var map = roommates[index].categoryPercentages ?? [:]
            if let value = values[id], value > 0 { map[category.rawValue] = value } else { map.removeValue(forKey: category.rawValue) }
            roommates[index].categoryPercentages = map.isEmpty ? nil : map
            try? db.collection(roommatesCol).document(id).setData(from: roommates[index])
        }
        refreshBills()
    }

    func deleteRoommate(_ roommate: Roommate) {
        guard let id = roommate.id else { return }
        db.collection(roommatesCol).document(id).delete()
        roommates.removeAll { $0.id == id }
        for i in allBills.indices where !allBills[i].isSettled && allBills[i].splitAmong.contains(roommate.name) {
            allBills[i].splitAmong.removeAll { $0 == roommate.name }
            allBills[i].payments?.removeValue(forKey: roommate.name)
            allBills[i].splitPercentages?.removeValue(forKey: roommate.name)
            if !allBills[i].splitAmong.isEmpty, allBills[i].splitAmong.allSatisfy({ allBills[i].remaining(for: $0) < 0.01 }) {
                allBills[i].isSettled = true
            }
            if let billId = allBills[i].id { try? db.collection(billsCol).document(billId).setData(from: allBills[i]) }
        }
        refreshBills()
    }
}
