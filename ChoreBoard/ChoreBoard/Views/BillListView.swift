//
//  BillListView.swift
//  BillSplit
//
//  All bills, in two sections: Unsettled and Settled
//

import SwiftUI

struct BillListView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var billViewModel: BillViewModel
    @EnvironmentObject var templateViewModel: TemplateViewModel

    private enum ActiveSheet: Identifiable {
        case add
        case edit(Bill)

        var id: String {
            switch self {
            case .add:
                return "add"
            case .edit(let bill):
                return bill.id ?? UUID().uuidString
            }
        }
    }

    @State private var activeSheet: ActiveSheet?

    var body: some View {
        NavigationStack {
            List {
                if billViewModel.roommates.isEmpty {
                    Text("Start by adding your roommates (including yourself) in the Roommates tab.")
                        .foregroundStyle(.secondary)
                }

                Section("Unsettled - total \(taka(billViewModel.totalUnsettled))") {
                    if billViewModel.unsettledBills.isEmpty {
                        Text("No unsettled bills").foregroundStyle(.secondary)
                    }
                    ForEach(billViewModel.unsettledBills) { bill in
                        row(for: bill)
                    }
                }

                Section("Settled") {
                    if billViewModel.settledBills.isEmpty {
                        Text("Nothing settled yet").foregroundStyle(.secondary)
                    }
                    ForEach(billViewModel.settledBills) { bill in
                        row(for: bill)
                    }
                }
            }
            .navigationTitle("Bills")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Logout") { authViewModel.signOut() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .add
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add Bill")
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .add:
                    BillFormView()
                        .environmentObject(billViewModel)
                        .environmentObject(templateViewModel)
                case .edit(let bill):
                    BillFormView(bill: bill)
                        .environmentObject(billViewModel)
                        .environmentObject(templateViewModel)
                }
            }
        }
    }

    // One row with tap-to-edit and swipe actions
    private func row(for bill: Bill) -> some View {
        BillRowView(bill: bill)
            .contentShape(Rectangle())
            .onTapGesture { activeSheet = .edit(bill) }
            .swipeActions(edge: .trailing) {
                Button("Delete", role: .destructive) {
                    billViewModel.deleteBill(bill)
                }
                Button("Edit") { activeSheet = .edit(bill) }
                    .tint(.blue)
            }
            .swipeActions(edge: .leading) {
                Button(bill.isSettled ? "Unsettle" : "Settled") {
                    billViewModel.toggleSettled(bill)
                }
                .tint(bill.isSettled ? .orange : .green)
            }
    }
}
