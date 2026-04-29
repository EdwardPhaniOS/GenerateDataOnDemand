//
//  PropertyDefinition.swift
//  GenerateDataOnDemand
//
//  Created by Vinh Phan on 28/4/26.
//

import SwiftUI

//Trach nhiem: Mo ta cac property/ field ma nguoi dung co the tao/ edit

@Observable
class PropertyDefinition: Identifiable {
    var id: UUID = UUID()
    var name: String = ""
    var desc: String = ""
    var type: PropertyType = .string

    init() { }

    init(presetProperty: PresetProperty) {
        name = presetProperty.name
        desc = presetProperty.description
        type = presetProperty.type
    }
}
