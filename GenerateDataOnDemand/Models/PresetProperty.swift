//
//  PresetProperty.swift
//  GenerateDataOnDemand
//
//  Created by Vinh Phan on 29/4/26.
//

import Foundation

struct PresetProperty: Codable, Hashable {
    var name: String
    var type: PropertyType
    var description: String
}

