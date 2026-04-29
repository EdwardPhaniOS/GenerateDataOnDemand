//
//  PresetCategory.swift
//  GenerateDataOnDemand
//
//  Created by Vinh Phan on 29/4/26.
//

import Foundation

struct PresetCategory: Codable, Identifiable {
    var id: String { name }
    var name: String
    var symbol: String
    var presets: [PresetProperty]
}
