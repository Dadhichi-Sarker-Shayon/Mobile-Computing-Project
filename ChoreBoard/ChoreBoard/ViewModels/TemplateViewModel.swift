//
//  TemplateViewModel.swift
//  ChoreBoard
//

import Foundation
import Combine
import SwiftUI

class TemplateViewModel: ObservableObject {
    @Published var defaultTemplates: [BillTemplate] = []
    @Published var customTemplates: [BillTemplate] = []
    @Published var errorMessage: String?

    var templates: [BillTemplate] {
        customTemplates + defaultTemplates
    }

    var allCategories: [BillCategory] {
        var result = BillCategory.allCases
        var seen = Set(result.map { $0.rawValue.lowercased() })
        for template in customTemplates {
            if seen.insert(template.category.rawValue.lowercased()).inserted {
                result.append(template.category)
            }
        }
        return result
    }

    private var userId: String = ""

    init() {
        loadTemplates()
    }

    func setUserId(_ userId: String) {
        guard self.userId != userId else { return }
        self.userId = userId
        loadCustomTemplates()
    }

    func icon(for category: BillCategory) -> String { category.icon }
    func color(for category: BillCategory) -> Color { category.color }

    func loadTemplates() {
        errorMessage = nil
        if let url = Bundle.main.url(forResource: "bill_templates", withExtension: "json") {
            do {
                let data = try Data(contentsOf: url)
                defaultTemplates = try JSONDecoder().decode([BillTemplate].self, from: data)
            } catch {
                errorMessage = "Could not read JSON: \(error.localizedDescription)"
            }
        } else {
            errorMessage = "JSON file not found"
        }
        loadCustomTemplates()
    }

    func addTemplate(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let nextId = max(1000, (templates.map(\.id).max() ?? 999) + 1)
        let template = BillTemplate(
            id: nextId,
            title: trimmed,
            category: BillCategory(rawValue: trimmed),
            isCustom: true
        )
        customTemplates.insert(template, at: 0)
        saveCustomTemplates()
    }

    func updateTemplate(_ template: BillTemplate) {
        guard let index = customTemplates.firstIndex(where: { $0.id == template.id }) else { return }
        let trimmed = template.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        customTemplates[index] = BillTemplate(
            id: template.id,
            title: trimmed,
            category: BillCategory(rawValue: trimmed),
            isCustom: true
        )
        saveCustomTemplates()
    }

    func deleteTemplate(_ template: BillTemplate) {
        customTemplates.removeAll { $0.id == template.id }
        saveCustomTemplates()
    }

    private var customTemplatesURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let safeUser = userId.isEmpty ? "default" : userId.replacingOccurrences(of: "/", with: "_")
        return docs.appendingPathComponent("custom_templates_\(safeUser).json")
    }

    private func loadCustomTemplates() {
        guard let data = try? Data(contentsOf: customTemplatesURL),
              let decoded = try? JSONDecoder().decode([BillTemplate].self, from: data) else {
            customTemplates = []
            return
        }
        customTemplates = decoded
    }

    private func saveCustomTemplates() {
        do {
            let data = try JSONEncoder().encode(customTemplates)
            try data.write(to: customTemplatesURL, options: .atomic)
        } catch {
            errorMessage = "Could not save template: \(error.localizedDescription)"
        }
    }
}
