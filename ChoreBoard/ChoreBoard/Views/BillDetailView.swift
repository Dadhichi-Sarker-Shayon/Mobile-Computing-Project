//
//  BillDetailView.swift
//  ChoreBoard
//

import SwiftUI

struct BillDetailView: View {
    @EnvironmentObject var billViewModel: BillViewModel
    @EnvironmentObject var templateViewModel: TemplateViewModel
    let billId: String?

    @State private var showingEdit = false
    @State private var payingName: String?
    @State private var paymentText = ""
    @State private var showingPaymentAlert = false

    var bill: Bill? { billViewModel.bill(withId: billId) }

    var body: some View {
        if let bill {
            List {
                summarySection(bill)
                membersSection(bill)
                actionsSection(bill)
            }
            .navigationTitle(bill.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Edit") { showingEdit = true } }
            .sheet(isPresented: $showingEdit) {
                BillFormView(bill: bill)
                    .environmentObject(billViewModel)
                    .environmentObject(templateViewModel)
            }
            .alert("Add payment", isPresented: $showingPaymentAlert) {
                TextField("Amount (৳)", text: $paymentText).keyboardType(.decimalPad)
                Button("Save") {
                    if let name = payingName, let amount = parseAmount(paymentText) {
                        billViewModel.recordPayment(bill, name: name, amount: amount)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                if let name = payingName {
                    Text("\(name) still owes \(taka(bill.remaining(for: name)))")
                }
            }
        } else {
            Text("This bill was deleted.").foregroundStyle(.secondary)
        }
    }

    private func summarySection(_ bill: Bill) -> some View {
        Section {
            HStack {
                Label(bill.category.rawValue, systemImage: templateViewModel.icon(for: bill.category))
                    .foregroundStyle(templateViewModel.color(for: bill.category))
                Spacer()
                Text(bill.date, style: .date).foregroundStyle(.secondary)
            }
            HStack { Text("Total"); Spacer(); Text(taka(bill.amount)).bold() }
            HStack { Text("Paid by"); Spacer(); Text(bill.paidBy) }
            HStack {
                Text(bill.usesPercentageSplit ? "Split" : "Each share")
                Spacer()
                Text(bill.usesPercentageSplit ? "By roommate %" : taka(bill.sharePerPerson))
            }
            VStack(alignment: .leading, spacing: 6) {
                ProgressView(value: bill.progress).tint(.green)
                if bill.isSettled {
                    Text("Fully settled").bold().foregroundStyle(.green)
                } else {
                    Text("Collected \(taka(bill.amount - bill.amountLeft)) · \(taka(bill.amountLeft)) left")
                        .font(.callout).bold()
                        .foregroundStyle(.orange)
                }
            }
        }
    }

    private func membersSection(_ bill: Bill) -> some View {
        Section("Who has paid") {
            ForEach(bill.splitAmong, id: \.self) { name in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(name).font(.headline)
                        Spacer()
                        if name == bill.paidBy {
                            Text("Paid the bill").foregroundStyle(.blue)
                        } else if bill.remaining(for: name) < 0.01 {
                            Label("Paid", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                        } else {
                            Text("\(taka(bill.remaining(for: name))) left").bold().foregroundStyle(.red)
                        }
                    }
                    let pctSuffix = bill.usesPercentageSplit ? " (\(formatPercent(bill.percentage(for: name)))%)" : ""
                    Text("Paid \(taka(bill.paidAmount(for: name))) of \(taka(bill.share(for: name)))\(pctSuffix)")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if name != bill.paidBy && bill.remaining(for: name) >= 0.01 && billViewModel.roommateNames.contains(name) {
                        HStack {
                            Button("Add payment") {
                                payingName = name; paymentText = ""; showingPaymentAlert = true
                            }
                            .buttonStyle(.bordered)
                            Button("Paid full") {
                                billViewModel.recordPayment(bill, name: name, amount: bill.remaining(for: name))
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.green)
                        }
                        .font(.caption)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func actionsSection(_ bill: Bill) -> some View {
        Section {
            if bill.isSettled {
                Button("Reset payments (mark as pending)") {
                    billViewModel.resetPayments(bill)
                }
                .foregroundStyle(.orange)
            } else {
                Button("Everyone paid") {
                    billViewModel.markAllPaid(bill)
                }
                .foregroundStyle(.green)
            }
        }
    }
}
