//
//  PlayerCard.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import Foundation
import SwiftData

enum CardTier {
    case silver
    case gold
    case chrome

    var title: String {
        switch self {
        case .silver: "Silver"
        case .gold: "Gold"
        case .chrome: "Chrome"
        }
    }
}

@Model
final class PlayerCard {
    var id: UUID
    var name: String
    var overall: Int
    var price: Int
    var isInTeam: Bool
    var position: String = "MID"
    var lineupSlot: Int?

    static let overallCap = 99

    init(id: UUID = UUID(), name: String, overall: Int, price: Int, isInTeam: Bool = false, position: String = "MID") {
        self.id = id
        self.name = name
        self.overall = overall
        self.price = price
        self.isInTeam = isInTeam
        self.position = position
    }

    var trainCost: Int { max(40, overall * 3) }

    var canTrain: Bool { overall < Self.overallCap }

    var tier: CardTier {
        switch overall {
        case 86...: .chrome
        case 75..<86: .gold
        default: .silver
        }
    }

    private static let catalog: [(name: String, overall: Int, price: Int, role: PlayerRole)] = [
        ("Kai Voss", 68, 140, .goalkeeper),
        ("Lena Ortiz", 72, 180, .defender),
        ("Milo Chen", 76, 320, .defender),
        ("Aria Quinn", 81, 480, .midfielder),
        ("Rex Dalton", 84, 640, .midfielder),
        ("Nova Hale", 88, 920, .forward),
        ("Soren Blake", 91, 1400, .forward),
        ("Ivo Maren", 94, 2100, .forward),
        ("Maya Flint", 72, 235, .goalkeeper),
        ("Tariq Moss", 87, 890, .goalkeeper),
        ("Noah Vale", 67, 130, .defender),
        ("Zara King", 86, 820, .defender),
        ("Eva Rook", 69, 160, .midfielder),
        ("Jules Frost", 91, 1470, .midfielder),
        ("Nico Vega", 70, 190, .forward),
        ("Avery Rhodes", 79, 410, .forward)
    ]

    static func makeCatalog(excluding names: Set<String> = []) -> [PlayerCard] {
        catalog.compactMap { entry in
            guard !names.contains(entry.name) else { return nil }
            return PlayerCard(name: entry.name, overall: entry.overall, price: entry.price, position: entry.role.rawValue)
        }
    }

    static func knownPosition(for name: String) -> String {
        catalog.first { $0.name == name }?.role.rawValue ?? PlayerRole.midfielder.rawValue
    }
}

enum PlayerRole: String, CaseIterable {
    case goalkeeper = "GK"
    case defender = "DEF"
    case midfielder = "MID"
    case forward = "FWD"

    var title: String {
        switch self {
        case .goalkeeper: "Goalkeepers"
        case .defender: "Defenders"
        case .midfielder: "Midfielders"
        case .forward: "Forwards"
        }
    }

    var matchContribution: String {
        switch self {
        case .goalkeeper: "A higher-rated keeper lowers the rival’s chance of scoring from open play."
        case .defender: "A higher-rated defender helps limit goals from the rival’s open play."
        case .midfielder: "Midfield OVR boosts your open-play attack. The midfielder takes set shots if the forward slot is open."
        case .forward: "Your forward takes set shots. Their OVR also boosts your chance of scoring from open play."
        }
    }
}

enum LineupSlot: Int, CaseIterable, Identifiable {
    case keeper = 1, leftBack = 2, rightBack = 4, midfield = 8, striker = 9

    var id: Int { rawValue }

    var role: PlayerRole {
        switch self {
        case .keeper: .goalkeeper
        case .leftBack, .rightBack: .defender
        case .midfield: .midfielder
        case .striker: .forward
        }
    }

    var position: String { role.rawValue }

    var title: String {
        switch self {
        case .keeper: "Goalkeeper"
        case .leftBack: "Left defender"
        case .rightBack: "Right defender"
        case .midfield: "Midfielder"
        case .striker: "Forward"
        }
    }

    func player(in cards: [PlayerCard]) -> PlayerCard? {
        cards.first { $0.isInTeam && $0.lineupSlot == rawValue && $0.position == position }
    }

    static func startIfSpace(_ player: PlayerCard, in cards: [PlayerCard]) {
        player.lineupSlot = allCases.first {
            $0.position == player.position && $0.player(in: cards) == nil
        }?.rawValue
    }
}

struct MatchLineup {
    let ratings: [LineupSlot: Int]
    let names: [LineupSlot: String]

    init(cards: [PlayerCard]) {
        let starters = LineupSlot.allCases.compactMap { slot in
            slot.player(in: cards).map { (slot, $0) }
        }
        ratings = Dictionary(uniqueKeysWithValues: starters.map { ($0.0, $0.1.overall) })
        names = Dictionary(uniqueKeysWithValues: starters.map { ($0.0, $0.1.name) })
    }

    var strength: Int { ratings.values.reduce(0, +) }
    var count: Int { ratings.count }

    var finisher: String {
        for slot in [LineupSlot.striker, .midfield, .leftBack, .rightBack, .keeper] {
            if let name = names[slot] { return name }
        }
        return "Academy striker"
    }
}
