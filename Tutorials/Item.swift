//
//  Item.swift
//  Tutorials
//
//  Created by Computing252P_G1_100 on 2026-12-13.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
