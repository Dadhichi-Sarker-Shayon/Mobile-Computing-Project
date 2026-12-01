//
//  BillFormView.swift
//  ChoreBoard
//

import SwiftUI

struct BillFormView: View {
    @EnvironmentObject var billViewModel: BillViewModel
    @EnvironmentObject var templateViewModel: TemplateViewModel
    @Environment(\.dismiss) private var dismiss

    var bill: Bill? = nil
    var template: BillTemplate? = nil

    @State private var title = ""
    @State private var category: BillCategory = .electricity
    @State private var amountText = ""
    @State private var paidBy = ""
    @State private var splitAmong: Set<String> = []
    @State private var date = Date()
    @State private var splitEqually = false

    private var availableCategories: [BillCategory] {
        var result = templateViewModel.allCategories
        if !result.contains(category) { result.append(category) }
        return result
    }

    private var selectableRoommates: [String] {
        guard let bill, bill.isSettled else { return billViewModel.roommateNames }
        var names = billViewModel.roommateNames
        for name in [bill.paidBy] + bill.splitAmong where !name.isEmpty && !names.contains(name) {
            names.append(name)
        }
        return names
    }

    private var parsedAmount: Double? { parseAmount(amountText) }

    private var selectedSplitAmong: [String] {
        selectableRoommates.filter { splitAmong.contains($0) }
    }

    private var configuredPercentages: [String: Double]? {
        guard let configured = billViewModel.categoryPercentages(for: category) else { return nil }
        let selected = Set(selectedSplitAmong)
        let relevant = configured.filter { selected.contains($0.key) }
        return relevant.isEmpty ? nil : relevant
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && parsedAmount != nil
            && selectableRoommates.contains(paidBy)
            && !selectedSplitAmong.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Bill") {
                    TextField("Title (e.g. Electricity - November)", text: $title)
                    Picker("Category", selection: $category) {
                        ForEach(availableCategories) { c in
                            Label(c.rawValue, systemImage: templateViewModel.icon(for: c)).tag(c)
                        }
                    }
                    TextField("Amount (৳)", text: $amountText).keyboardType(.decimalPad)
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }

                Section("Paid by") {
                    Picker("Who paid?", selection: $paidBy) {
                        if paidBy.isEmpty { Text("Select").tag("") }
                        ForEach(selectableRoommates, id: \.self) { name in Text(name).tag(name) }
                    }
                }

                Section {
                    if selectableRoommates.isEmpty {
                        Text("Add roommates in the Roommates tab first.").font(.footnote).foregroundStyle(.secondary)
                    }
                    if configuredPercentages != nil {
                        Toggle("Split equally instead of roommate %", isOn: $splitEqually)
                    }
                    ForEach(selectableRoommates, id: \.self) { name in
                        Toggle(name, isOn: Binding(
                            get: { splitAmong.contains(name) },
                            set: { if $0 { splitAmong.insert(name) } else { splitAmong.remove(name) } }
                        ))
                    }
                    if let amount = parsedAmount, !selectedSplitAmong.isEmpty {
                        if !splitEqually && configuredPercentages != nil {
                            Text("Split using \(category.rawValue) roommate percentages.").font(.callout).bold()
                        } else {
                            Text("Each person pays \(taka(amount / Double(selectedSplitAmong.count)))").font(.callout).bold()
                        }
                    }
                } header: {
                    Text("Split among")
                } footer: {
                    if selectableRoommates.isEmpty {
                        Text("At least one roommate is needed before saving a bill.")
                    }
                }
            }
            .navigationTitle(bill == nil ? "New Bill" : "Edit Bill")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(); dismiss() }.disabled(!canSave)
                }
            }
            .onAppear(perform: fillForm)
        }
    }

    private func formatAmount(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(value)
    }

    private func fillForm() {
        let valid = Set(selectableRoommates)
        if let bill {
            title = bill.title
            category = bill.category
            amountText = formatAmount(bill.amount)
            paidBy = valid.contains(bill.paidBy) ? bill.paidBy : (selectableRoommates.first ?? "")
            splitAmong = Set(bill.splitAmong).intersection(valid)
            date = bill.date
            splitEqually = bill.splitEqually ?? false
        } else {
            paidBy = selectableRoommates.first ?? ""
            splitAmong = valid
            splitEqually = false
            if let template {
                title = template.title
                category = template.category
                if let typical = template.typicalAmount, typical > 0 { amountText = formatAmount(typical) }
                if let dueDay = template.dueDay, dueDay > 0 { date = dueDateForCurrentMonth(day: dueDay) }
            }
        }
    }

    private func dueDateForCurrentMonth(day: Int) -> Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month], from: Date())
        guard let start = calendar.date(from: components),
              let range = calendar.range(of: .day, in: .month, for: start) else { return Date() }
        components.day = min(max(1, day), range.count)
        return calendar.date(from: components) ?? Date()
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, let amount = parsedAmount else { return }
        let people = selectedSplitAmong
        guard !people.isEmpty, selectableRoommates.contains(paidBy) else { return }
        if var existing = bill {
            existing.title = trimmedTitle
            existing.category = category
            existing.amount = amount
            existing.paidBy = paidBy
            existing.splitAmong = people
            existing.date = date
            existing.splitEqually = splitEqually ? true : nil
            if existing.isSettled {
                if splitEqually { existing.splitPercentages = nil }
                else if existing.splitPercentages == nil || existing.category != bill?.category {
                    existing.splitPercentages = configuredPercentages
                }
            } else {
                existing.splitPercentages = nil
            }
            existing.payments = existing.payments?.filter { Set(people).contains($0.key) }
            billViewModel.updateBill(existing)
        } else {
            billViewModel.addBill(title: trimmedTitle, category: category, amount: amount,
                                  paidBy: paidBy, splitAmong: people, date: date, splitEqually: splitEqually)
        }
    }
}
