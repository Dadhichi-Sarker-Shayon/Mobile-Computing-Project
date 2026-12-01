//
//  TemplatesView.swift
//  ChoreBoard
//

import SwiftUI
import FirebaseAuth

struct TemplatesView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var billViewModel: BillViewModel
    @EnvironmentObject var templateViewModel: TemplateViewModel

    private enum TemplateSheet: Identifiable {
        case createBill(BillTemplate)
        case newTemplate
        case editTemplate(BillTemplate)

        var id: String {
            switch self {
            case .createBill(let template): return "bill-\(template.id)"
            case .newTemplate: return "new-template"
            case .editTemplate(let template): return "edit-\(template.id)"
            }
        }
    }

    @State private var activeSheet: TemplateSheet?

    var body: some View {
        NavigationStack {
            List {
                if let error = templateViewModel.errorMessage {
                    Text(error).foregroundStyle(.red)
                }

                if !templateViewModel.customTemplates.isEmpty {
                    Section("My Templates") {
                        ForEach(templateViewModel.customTemplates) { template in
                            templateRow(template)
                                .swipeActions(edge: .trailing) {
                                    Button("Delete", role: .destructive) {
                                        templateViewModel.deleteTemplate(template)
                                    }
                                    Button("Edit") {
                                        activeSheet = .editTemplate(template)
                                    }
                                    .tint(.blue)
                                }
                        }
                    }
                }

                Section(templateViewModel.customTemplates.isEmpty ? "Templates" : "Default Templates") {
                    ForEach(templateViewModel.defaultTemplates) { template in
                        templateRow(template)
                    }
                }
            }
            .navigationTitle("Templates")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { activeSheet = .newTemplate } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create Template")
                }
            }
            .onAppear {
                templateViewModel.setUserId(authViewModel.user?.uid ?? "")
                if templateViewModel.defaultTemplates.isEmpty { templateViewModel.loadTemplates() }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .createBill(let template):
                    BillFormView(template: template)
                        .environmentObject(billViewModel)
                        .environmentObject(templateViewModel)
                case .newTemplate:
                    TemplateFormView { title in
                        templateViewModel.addTemplate(title: title)
                    }
                case .editTemplate(let existing):
                    TemplateFormView(initialTitle: existing.title) { title in
                        var updated = existing
                        updated.title = title
                        templateViewModel.updateTemplate(updated)
                    }
                }
            }
        }
    }

    private func templateRow(_ template: BillTemplate) -> some View {
        Button { activeSheet = .createBill(template) } label: {
            HStack(spacing: 12) {
                Image(systemName: template.category.icon)
                    .foregroundStyle(template.category.color)
                    .frame(width: 28)
                VStack(alignment: .leading) {
                    Text(template.title).foregroundStyle(.primary)
                    if let dueDay = template.dueDay, dueDay > 0 {
                        Text("Usually due on day \(dueDay)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if let amount = template.typicalAmount, amount > 0 {
                    Text(taka(amount)).foregroundStyle(.secondary)
                }
            }
            .contentShape(Rectangle())
        }
    }
}

struct TemplateFormView: View {
    @Environment(\.dismiss) private var dismiss

    var initialTitle: String = ""
    let onSave: (String) -> Void
    @State private var title = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Template Name") {
                    TextField("Name (e.g. Laundry, Netflix, Cleaning)", text: $title)
                }
            }
            .navigationTitle(initialTitle.isEmpty ? "New Template" : "Edit Template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(title)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear { title = initialTitle }
        }
    }
}
