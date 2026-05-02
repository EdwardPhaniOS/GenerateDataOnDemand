//
//  ContentView.swift
//  GenerateDataOnDemand
//
//  Created by Vinh Phan on 28/4/26.
//

import SwiftUI
import FoundationModels

struct ContentView: View {

    @Bindable private var viewModel: ContentViewVM = ContentViewVM()

    var body: some View {
        NavigationStack {
            Form {
                Section("What kind of data are you making") {
                    TextField("Enter your prompt...", text: $viewModel.prompt, prompt: Text("e.g. \"University students\", or \"Fictional superheroes\". "), axis: .vertical)
                        .lineLimit(3...6)
                        .labelsHidden()
                }

                ForEach(viewModel.properties.enumerated(), id: \.element.id) { (index, property) in
                    Section {
                        PropertyRow(propery: property)

                        Button("Remove Property", systemImage: "trash") {
                            viewModel.removeProperties(property: property)
                        }
                    }
                }

                Section {
                    Menu("Add Property", systemImage: "plus") {
                        Button("Blank") {
                            viewModel.addProperty(property: PropertyDefinition())
                        }

                        Divider()

                        ForEach(viewModel.presetCategories) { category in
                            Menu(category.name, systemImage: category.symbol) {

                                ForEach(category.presets, id: \.self) { preset in
                                    Button(preset.name) {
                                        viewModel.properties.append(PropertyDefinition(presetProperty: preset))
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Number of Items: \(Int(viewModel.itemCount))") {
                    Slider(value: $viewModel.itemCount, in: Double(ContentViewVM.batchSize)...1000, step: Double(ContentViewVM.batchSize))
                        .labelsHidden()
                }

                if viewModel.previewJSON.isEmpty == false {
                    Section("Generated Output") {
                        Text(viewModel.previewJSON)
                            .fontDesign(.monospaced)
                            .textSelection(.enabled)
                    }

                    if viewModel.totalItemCount > ContentViewVM.batchSize {
                        Text("and \(viewModel.totalItemCount - ContentViewVM.batchSize) more...")
                            .foregroundStyle(.secondary)
                    }
                }

                if let message = viewModel.errMessage {
                    Section {
                        Text(message)
                            .foregroundStyle(.red)
                    }
                }
            }
            .toolbar(content: {
                ToolbarItemGroup {
                    if viewModel.generatedJSON.isEmpty == false && viewModel.isGenerating == false {
                        Button("Copy to Clipboard", systemImage: "doc.on.doc") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(viewModel.generatedJSON, forType: .string)
                        }
                        .labelStyle(.titleAndIcon)
                    }

                    if viewModel.isGenerating {
                        ProgressView()
                    } else {
                        Button("Generate", systemImage: "sparkles") {
                            viewModel.generate()
                        }
                        .disabled(!viewModel.canGenerate)
                    }
                }
            })
            .navigationTitle("Generate Data On Demand")
            .formStyle(.grouped)
        }
    }

    func updatePreview(_ allItems: [[String: Any]]) {
        viewModel.totalItemCount = allItems.count

        let previewItems = Array(allItems.prefix(ContentViewVM.batchSize))
        viewModel.previewJSON = makeJSON(from: previewItems)
    }

    func buildScheme(count: Int) throws -> GenerationSchema {
        let schemeProperties: [DynamicGenerationSchema.Property] = viewModel.properties.map { propertyDef in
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

            for property in viewModel.properties {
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
