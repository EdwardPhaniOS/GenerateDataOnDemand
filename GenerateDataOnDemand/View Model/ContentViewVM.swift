//
//  ContenViewVM.swift
//  GenerateDataOnDemand
//
//  Created by Vinh Phan on 2/5/26.
//

import Foundation
import FoundationModels

@Observable
class ContentViewVM {

    var properties: [PropertyDefinition] = []
    var prompt: String = ""
    var generatedJSON = ""
    var isGenerating: Bool = false
    var presetCategories: [PresetCategory] = Bundle.main.decode("Presets.json")
    private var promptVariations: [String] = Bundle.main.decode("PromptVariations.json")

    static let batchSize: Int = 10
    var itemCount: Double = Double(ContentViewVM.batchSize)
    var totalItemCount: Int = 0
    var previewJSON: String = ""
    var errMessage: String?

    var canGenerate: Bool {
        return isGenerating == false
        || prompt.isEmpty == false
        || properties.isEmpty == false
        || properties.allSatisfy({ $0.name.isEmpty == false })
    }

    func addProperty(property: PropertyDefinition) {
        properties.append(PropertyDefinition())
    }

    func removeProperties(property: PropertyDefinition) {
        properties.removeAll { $0.id == property.id }
    }

    func generate() {
        isGenerating = true
        generatedJSON = ""
        previewJSON = ""
        errMessage = nil
        totalItemCount = 0

        promptVariations.shuffle()

        Task {
            defer { isGenerating = false }

            do {
                let batchCount: Int = Int(itemCount) / Self.batchSize
                let scheme = try buildScheme(count: Self.batchSize)
                var allItems: [[String: Any]] = []

                for batchIndex in 0..<batchCount {
                    let variation = promptVariations[batchIndex % promptVariations.count]
                    let instructions = "You are a mock data generator. Generate realistic, plausible sample data based on the user's description. Use only real places and names. \(variation)"

                    let session = LanguageModelSession(instructions: instructions)

                    let options = GenerationOptions(
                        sampling: .random(probabilityThreshold: 1, seed: .random(in: 0...1000)),
                        temperature: 1)

                    let fullPrompt: String = "\(prompt)\n\nSeed: \(Int.random(in: 0...999999))"

                    var newItems: [[String: Any]] = []

                    for try await result in session.streamResponse(to: fullPrompt, schema: scheme, options: options) {
                        guard let generated = try? result.content.value([GeneratedContent].self, forProperty: "items")
                        else { continue }

                        newItems = parseItems(generated)

                        await MainActor.run {
                            updatePreview(allItems + newItems)
                        }
                    }

                    allItems.append(contentsOf: newItems)
                }

                generatedJSON = makeJSON(from: allItems)

            } catch {
                errMessage = error.localizedDescription
            }
        }
    }

    func updatePreview(_ allItems: [[String: Any]]) {
        totalItemCount = allItems.count

        let previewItems = Array(allItems.prefix(Self.batchSize))
        previewJSON = makeJSON(from: previewItems)
    }

    func buildScheme(count: Int) throws -> GenerationSchema {
        let schemeProperties: [DynamicGenerationSchema.Property] = properties.map { propertyDef in
            DynamicGenerationSchema.Property(name: propertyDef.name.camelCased,
                                             description: propertyDef.desc.isEmpty ? nil : propertyDef.desc,
                                             schema: propertyDef.type.dynamicScheme)
        }

        let itemScheme = DynamicGenerationSchema(name: "Item", properties: schemeProperties)
        let rootScheme = DynamicGenerationSchema(name: "Result", properties: [.init(name: "items", schema: .init(arrayOf: itemScheme, minimumElements: count, maximumElements: count))])
        return try GenerationSchema(root: rootScheme, dependencies: [itemScheme])
    }

    func parseItems(_ generatedContent: [GeneratedContent]) -> [[String: Any]] {
        let items = generatedContent.compactMap { content in
            var dict: [String: Any] = [:]

            for property in properties {
                let key = property.name.camelCased
                let value = property.type.extractValue(from: content, key: key)

                dict[key] = value
            }

            return dict.isEmpty ? nil : dict
        }

        return items
    }

    func makeJSON(from items: [[String: Any]]) -> String {
        if let jsonData = try? JSONSerialization.data(withJSONObject: items, options: [.prettyPrinted, .sortedKeys]) {
            return String(decoding: jsonData, as: UTF8.self)
        } else {
            return ""
        }
    }
}
