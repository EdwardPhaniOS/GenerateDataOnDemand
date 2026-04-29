//
//  PropertyRow.swift
//  GenerateDataOnDemand
//
//  Created by Vinh Phan on 28/4/26.
//

import SwiftUI

struct PropertyRow: View {
    @Bindable var propery: PropertyDefinition

    var body: some View {
        VStack {
            TextField("Property Name: ", text: $propery.name, prompt: Text("Enter property name"))
            TextField("Description: ", text: $propery.desc, prompt: Text("Enter description"))

            Picker("Selection", selection: $propery.type) {
                ForEach(PropertyType.allCases) { type in
                    Text(type.rawValue).tag(type)
                }
            }
        }
    }
}

#Preview {
    PropertyRow(propery: PropertyDefinition())
}
