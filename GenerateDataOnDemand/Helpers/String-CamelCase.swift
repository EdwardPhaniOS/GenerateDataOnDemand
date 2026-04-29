//
//  String-Camel.swift
//  GenerateDataOnDemand
//
//  Created by Vinh Phan on 29/4/26.
//

import Foundation

extension String {
    var camelCased: String {
        let separator = CharacterSet.alphanumerics.inverted
        let components = self.lowercased().components(separatedBy: separator).filter { !$0.isEmpty }

        guard let first = components.first else { return "" }

        return first + components.dropFirst().map({ $0.capitalized }).joined()
    }
}
