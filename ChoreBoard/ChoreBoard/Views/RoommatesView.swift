//
//  RoommatesView.swift
//  ChoreBoard
//

import SwiftUI

struct RoommatesView: View {
    @EnvironmentObject var billViewModel: BillViewModel
    @EnvironmentObject var templateViewModel: TemplateViewModel
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Add roommate") {
                    HStack {
                        TextField("Name", text: $newName)
                        Button("Add") {
                            billViewModel.addRoommate(name: newName)
                            newName = ""
                        }
                        .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }

                Section("Roommates (\(billViewModel.roommates.count))") {
                    if billViewModel.roommates.isEmpty {
                        Text("Add yourself and your roommates.").foregroundStyle(.secondary)
                    }
                    ForEach(billViewModel.roommates) { roommate in
                        Label(roommate.name, systemImage: "person.fill")
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            billViewModel.deleteRoommate(billViewModel.roommates[index])
                        }
                    }
                }

                if !billViewModel.roommates.isEmpty {
                    Section {
                        ForEach(templateViewModel.allCategories) { category in
                            NavigationLink {
                                CategoryPercentagesEditorView(category: category)
                                    .environmentObject(billViewModel)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: templateViewModel.icon(for: category))
                                        .foregroundStyle(templateViewModel.color(for: category))
                                        .frame(width: 24)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(category.rawValue)
                                        Text(categorySummary(category))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    categoryBadge(category)
                                }
                            }
                        }
                    } header: {
                        Text("Split percentages by bill type")
                    } footer: {
                        Text("Bills without assigned percentages split equally. If percentages do not total 100%, shares scale proportionally.")
                    }
                }
            }
            .navigationTitle("Roommates")
        }
    }

    private func categorySummary(_ category: BillCategory) -> String {
        let entries = billViewModel.roommates.compactMap { roommate -> String? in
            guard let pct = roommate.percentage(for: category) else { return nil }
            return "\(roommate.name) \(formatPercent(pct))%"
        }
        return entries.isEmpty ? "Equal split among roommates" : entries.joined(separator: " · ")
    }

    @ViewBuilder
    private func categoryBadge(_ category: BillCategory) -> some View {
        let total = billViewModel.categoryPercentages(for: category)?.values.reduce(0, +) ?? 0
        if total <= 0 {
            Text("Equal").font(.caption).foregroundStyle(.secondary)
        } else {
            Text("\(formatPercent(total))%")
                .font(.caption).bold()
                .foregroundStyle(abs(total - 100) < 0.05 ? .green : .orange)
        }
    }
}

struct CategoryPercentagesEditorView: View {
    @EnvironmentObject var billViewModel: BillViewModel
    @Environment(\.dismiss) private var dismiss

    let category: BillCategory
    @State private var inputs: [String: String] = [:]

    private var parsedValues: [String: Double] {
        var result: [String: Double] = [:]
        for roommate in billViewModel.roommates {
            guard let id = roommate.id else { continue }
            let normalized = (inputs[id] ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: ",", with: ".")
            if let value = Double(normalized), value > 0 {
                result[id] = min(100, value)
            }
        }
        return result
    }

    private var totalPercentage: Double { parsedValues.values.reduce(0, +) }

    var body: some View {
        Form {
            Section {
                ForEach(billViewModel.roommates) { roommate in
                    if let id = roommate.id {
                        HStack {
                            Label(roommate.name, systemImage: "person.fill")
                            Spacer()
                            TextField("0", text: Binding(
                                get: { inputs[id] ?? "" },
                                set: { inputs[id] = $0 }
                            ))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 72)
                            .textFieldStyle(.roundedBorder)
                            Text("%").foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("\(category.rawValue) split")
            } footer: {
                if totalPercentage <= 0 {
                    Text("No percentages set — \(category.rawValue) bills will split equally.")
                } else if abs(totalPercentage - 100) < 0.05 {
                    Text("Total: 100% — shares match these exact percentages.").foregroundStyle(.green)
                } else {
                    Text("Total: \(formatPercent(totalPercentage))% — shares scale proportionally to 100%.").foregroundStyle(.orange)
                }
            }

            Section {
                Button("Clear percentages (default equal)", role: .destructive) {
                    inputs = [:]
                }
            }
        }
        .navigationTitle(category.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    billViewModel.updateCategoryPercentages(for: category, values: parsedValues)
                    dismiss()
                }
            }
        }
        .onAppear {
            for roommate in billViewModel.roommates {
                if let id = roommate.id, let value = roommate.percentage(for: category) {
                    inputs[id] = formatPercent(value)
                }
            }
        }
    }
}
