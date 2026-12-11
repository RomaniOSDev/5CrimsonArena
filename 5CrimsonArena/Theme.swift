//
//  Theme.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI

enum Theme {
    static let bgColor = Color(hex: 0x070308)
    static let accentRed = Color(hex: 0xE1062C)
    static let muted = Color(hex: 0xBBB1BB)
    static let silver = Color(hex: 0xE4E8EE)
    static let gold = Color(hex: 0xE6B325)

    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("BarlowCondensed-ExtraBold", size: size, relativeTo: style)
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

enum ArenaFormat {
    static func number(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}
