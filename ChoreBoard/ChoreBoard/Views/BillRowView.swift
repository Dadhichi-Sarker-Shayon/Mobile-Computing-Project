//
//  BillRowView.swift
//  BillSplit
//

import SwiftUI

struct BillRowView: View {
    @EnvironmentObject var templateViewModel: TemplateViewModel
    let bill: Bill

    var body: some View {
        HStack(spacing: 12) {
            // Category icon
            Image(systemName: templateViewModel.icon(for: bill.category))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(templateViewModel.color(for: bill.category))
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 3) {
                Text(bill.title)
                    .font(.headline)
                    .strikethrough(bill.isSettled)
                Text("Paid by \(bill.paidBy)")
                    .font(.caption)
                if bill.usesPercentageSplit {
                    Text(percentageSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("\(bill.splitAmong.count) people - \(taka(bill.sharePerPerson)) each")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text(taka(bill.amount))
                    .font(.headline)
                Text(bill.date, style: .date)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .opacity(bill.isSettled ? 0.6 : 1)
    }

    private var percentageSummary: String {
        bill.splitAmong
            .map { "\($0) \(formatPercent(bill.percentage(for: $0)))%" }
            .joined(separator: " · ")
    }
}

#Preview {
    BillRowView(bill: Bill(title: "Electricity Bill", category: .electricity, amount: 1800,
                           paidBy: "Sabbir", splitAmong: ["Sabbir", "Rafi", "Tanvir"], date: Date()))
        .environmentObject(TemplateViewModel())
        .padding()
}
