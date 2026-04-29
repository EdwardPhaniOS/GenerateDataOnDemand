//
//  PropertyType.swift
//  GenerateDataOnDemand
//
//  Created by Vinh Phan on 28/4/26.
//

import Foundation
import FoundationModels

//Trach nhiem: Data type ma user thay va tuong tac
enum PropertyType: String, CaseIterable, Identifiable, Codable {
    case string = "String"
    case integer = "Integer"
    case boolean = "Boolean"
    case double = "Double"

    var id: Self { self }

    var dynamicScheme: DynamicGenerationSchema {
        switch self {
        case .string: .init(type: String.self)
        case .integer: .init(type: Int.self)
        case .boolean: .init(type: Bool.self)
        case .double: .init(type: Double.self)
        }
    }

    func extractValue(from item: GeneratedContent, key: String) -> Any? {
        //Convert data type ma user thay va tuong tac thanh data type cua Generated Content, tu do lay duoc du lieu tu Generated Content
        switch self {
        case .string: try? item.value(String.self, forProperty: key)
        case .integer: try? item.value(Int.self, forProperty: key)
        case .boolean: try? item.value(Bool.self, forProperty: key)
        case .double: try? item.value(Double.self, forProperty: key)
        }
    }
}
