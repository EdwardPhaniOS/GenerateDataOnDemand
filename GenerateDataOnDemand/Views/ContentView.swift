//
//  ContentView.swift
//  GenerateDataOnDemand
//
//  Created by Vinh Phan on 28/4/26.
//

import SwiftUI
import FoundationModels

struct ContentView: View {

    @State private var properties: [PropertyDefinition] = []
    @State private var prompt: String = ""
    @State private var generatedJSON = ""
    @State private var isGenerating: Bool = false
    private var presetCategories: [PresetCategory] = Bundle.main.decode("Presets.json")
    @State private var promptVariations: [String] = Bundle.main.decode("PromptVariations.json")

    private static let batchSize: Int = 10
    @State private var itemCount: Double = Double(Self.batchSize)
    @State private var totalItemCount: Int = 0
    @State private var previewJSON: String = ""
    @State private var errMessage: String?

    private var canGenerate: Bool {
        return isGenerating == false
        || prompt.isEmpty == false
        || properties.isEmpty == false
        || properties.allSatisfy({ $0.name.isEmpty == false })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("What kind of data are you making") {
                    TextField("Enter your prompt...", text: $prompt, prompt: Text("e.g. \"University students\", or \"Fictional superheroes\". "), axis: .vertical)
                        .lineLimit(3...6)
                        .labelsHidden()
                }

                ForEach(properties.enumerated(), id: \.element.id) { (index, property) in
                    Section {
                        PropertyRow(propery: property)

                        Button("Remove Property", systemImage: "trash") {
                            properties.removeAll { $0.id == property.id }
                        }
                    }
                }

                Section {
                    Menu("Add Property", systemImage: "plus") {
                        Button("Blank") {
                            properties.append(PropertyDefinition())
                        }

                        ForEach(presetCategories) { category in
                            Menu(category.name, systemImage: category.symbol) {

                                ForEach(category.presets, id: \.self) { preset in
                                    Button(preset.name) {
                                        properties.append(PropertyDefinition(presetProperty: preset))
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Number of Items: \(Int(itemCount))") {
                    Slider(value: $itemCount, in: Double(Self.batchSize)...1000, step: Double(Self.batchSize))
                        .labelsHidden()
                }

                if previewJSON.isEmpty == false {
                    Section("Generated Output") {
                        Text(previewJSON)
                            .fontDesign(.monospaced)
                            .textSelection(.enabled)
                    }

                    if totalItemCount > Self.batchSize {
                        Text("and \(totalItemCount - Self.batchSize) more...")
                            .foregroundStyle(.secondary)
                    }
                }

                if let errMessage {
                    Section {
                        Text(errMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .toolbar(content: {
                ToolbarItemGroup {
                    if generatedJSON.isEmpty == false && isGenerating == false {
                        Button("Copy to Clipboard", systemImage: "doc.on.doc") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(generatedJSON, forType: .string)
                        }
                        .labelStyle(.titleAndIcon)
                    }

                    if isGenerating {
                        ProgressView()
                    } else {
                        Button("Generate", systemImage: "sparkles") {
                            generate()
                        }
                        .disabled(!canGenerate)
                    }
                }
            })
            .navigationTitle("Generate Data On Demand")
            .formStyle(.grouped)
        }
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

#Preview {
    ContentView()
}
