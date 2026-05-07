//
//  Item.swift
//  HabitTracker
//
//  Created by akram alex on 2026/5/7.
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
