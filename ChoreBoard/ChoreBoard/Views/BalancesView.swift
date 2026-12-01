//
//  BalancesView.swift
//  ChoreBoard
//

import SwiftUI

struct BalancesView: View {
    @EnvironmentObject var billViewModel: BillViewModel
    @EnvironmentObject var templateViewModel: TemplateViewModel

    private enum AuditFilter: String, CaseIterable {
        case all = "All", unsettled = "Unsettled", settled = "Settled"
    }

    @State private var auditFilter: AuditFilter = .all

    private var filteredBills: [Bill] {
        switch auditFilter {
        case .all: return billViewModel.bills.sorted { $0.date > $1.date }
        case .unsettled: return billViewModel.unsettledBills
        case .settled: return billViewModel.settledBills
        }
    }

    private var auditMembers: [(name: String, isFormer: Bool)] {
        billViewModel.roommateNames.map { ($0, false) } + billViewModel.formerRoommateNames.map { ($0, true) }
    }

    var body: some View {
        NavigationStack {
            List {
                summarySection
                settlementsSection
                roommatesSection
                billAuditSection
            }
            .navigationTitle("Balances")
        }
    }

    private var summarySection: some View {
        let unsettled = billViewModel.totalUnsettled
        let left = billViewModel.totalAmountLeft
        let collected = max(0, unsettled - left)
        let settledTotal = billViewModel.settledBills.reduce(0) { $0 + $1.amount }
        let progress = unsettled > 0 ? min(1, max(0, collected / unsettled)) : 1

        return Section("Summary") {
            HStack { Text("Total unsettled bills"); Spacer(); Text(taka(unsettled)).bold() }
            HStack { Text("Paid so far"); Spacer(); Text(taka(collected)).foregroundStyle(.green).bold() }
            HStack {
                Text("Left to pay"); Spacer()
                Text(taka(left)).bold().foregroundStyle(left >= 0.01 ? .orange : .green)
            }
            if unsettled > 0 { ProgressView(value: progress).tint(.green) }
            HStack {
                Text("Settled bills (\(billViewModel.settledBills.count))"); Spacer()
                Text(taka(settledTotal)).foregroundStyle(.secondary).bold()
            }
        }
    }

    private var settlementsSection: some View {
        Section("Who owes whom") {
            if auditMembers.isEmpty {
                Text("No roommates yet").foregroundStyle(.secondary)
            } else if billViewModel.settlements.isEmpty {
                Label("Everyone is settled up", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                ForEach(billViewModel.settlements) { t in
                    HStack {
                        Text(t.from).bold()
                        Image(systemName: "arrow.right").font(.caption).foregroundStyle(.secondary)
                        Text(t.to).bold()
                        Spacer()
                        Text(taka(t.amount)).bold().foregroundStyle(.red)
                    }
                }
            }
        }
    }

    private var roommatesSection: some View {
        Section("Each roommate") {
            if auditMembers.isEmpty { Text("No roommates yet").foregroundStyle(.secondary) }
            ForEach(auditMembers, id: \.name) { member in
                BalanceRow(
                    name: member.name,
                    isFormer: member.isFormer,
                    paid: billViewModel.totalPaid(by: member.name),
                    share: billViewModel.totalShare(of: member.name),
                    lifetimeShare: billViewModel.totalShare(of: member.name, includeSettled: true),
                    leftToPay: billViewModel.totalRemainingToPay(by: member.name),
                    balance: billViewModel.balance(of: member.name)
                )
            }
        }
    }

    private var billAuditSection: some View {
        Section {
            Picker("Filter bills", selection: $auditFilter) {
                ForEach(AuditFilter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            if filteredBills.isEmpty {
                Text("No bills in this view").foregroundStyle(.secondary)
            } else {
                ForEach(filteredBills) { bill in
                    NavigationLink {
                        BillDetailView(billId: bill.id)
                            .environmentObject(billViewModel)
                            .environmentObject(templateViewModel)
                    } label: {
                        BillAuditRow(bill: bill)
                    }
                }
            }
        } header: {
            Text("Bill-by-bill audit")
        } footer: {
            Text("Tap any bill to view shares or record partial/full payments.")
        }
    }
}

struct BalanceRow: View {
    let name: String, isFormer: Bool
    let paid: Double, share: Double, lifetimeShare: Double, leftToPay: Double, balance: Double

    var body: some View {
        let status = balance > 0.01 ? "gets back \(taka(balance))" : (balance < -0.01 ? "owes \(taka(-balance))" : "all settled")
        let color: Color = balance > 0.01 ? .green : (balance < -0.01 ? .red : .secondary)
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(isFormer ? "\(name) (Former)" : name).font(.headline)
                Spacer()
                Text(status).bold().foregroundStyle(color)
            }
            Text("Open paid \(taka(paid)) · Share \(taka(share)) · Lifetime \(taka(lifetimeShare))")
                .font(.caption).foregroundStyle(.secondary)
            if leftToPay >= 0.01 {
                Text("Left to pay: \(taka(leftToPay))").font(.caption2).foregroundStyle(.red)
            }
        }
        .padding(.vertical, 2)
    }
}

struct BillAuditRow: View {
    @EnvironmentObject var templateViewModel: TemplateViewModel
    let bill: Bill

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Image(systemName: templateViewModel.icon(for: bill.category))
                    .foregroundStyle(templateViewModel.color(for: bill.category))
                Text(bill.title).font(.headline)
                Spacer()
                Text(taka(bill.amount)).font(.headline)
            }
            HStack {
                Text("Paid by \(bill.paidBy) ·").font(.caption).foregroundStyle(.blue)
                Text(bill.date, style: .date).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text(bill.isSettled ? "Settled" : "\(taka(bill.amountLeft)) left")
                    .font(.caption).bold().foregroundStyle(bill.isSettled ? .green : .orange)
            }
            ForEach(bill.splitAmong, id: \.self) { name in
                HStack { Text(name).font(.caption); Spacer(); memberStatus(for: name) }
            }
        }
        .padding(.vertical, 3)
    }

    @ViewBuilder
    private func memberStatus(for name: String) -> some View {
        let paid = bill.paidAmount(for: name), left = bill.remaining(for: name)
        if name == bill.paidBy {
            Text("Paid bill (share \(taka(bill.share(for: name))))").font(.caption2).foregroundStyle(.blue)
        } else if left < 0.01 {
            Label("Paid \(taka(paid))", systemImage: "checkmark.circle.fill").font(.caption2).foregroundStyle(.green)
        } else if paid > 0.01 {
            Text("Paid \(taka(paid)) · \(taka(left)) left").font(.caption2).foregroundStyle(.orange)
        } else {
            Text("Not paid · owes \(bill.paidBy) \(taka(left))").font(.caption2).foregroundStyle(.red)
        }
    }
}
