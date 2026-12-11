//
//  GameState.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import Foundation
import SwiftData

@Model
final class GameState {
    var coins: Int
    var wins: Int
    /// 0 is the silver cup. 1 is the golden crown.
    var crownLevel: Int
    var lastSeen: Date
    var lastDrillAt: Date?
    /// Wins inside the current club cup. A loss or a draw resets this to 0.
    var cupWins: Int = 0
    var tournamentTitles: Int = 0
    var lineupPrepared: Bool = false

    init(
        coins: Int = 420,
        wins: Int = 0,
        crownLevel: Int = 0,
        lastSeen: Date = .now,
        cupWins: Int = 0,
        tournamentTitles: Int = 0
    ) {
        self.coins = coins
        self.wins = wins
        self.crownLevel = crownLevel
        self.lastSeen = lastSeen
        self.cupWins = cupWins
        self.tournamentTitles = tournamentTitles
    }

    var holdsCrown: Bool { crownLevel >= 1 }

    func pendingCoins(teamOverall: Int, now: Date = .now) -> Int {
        guard teamOverall > 0 else { return 0 }
        let minutes = min(240, Int(now.timeIntervalSince(lastSeen) / 60))
        guard minutes > 0 else { return 0 }
        return minutes * max(1, teamOverall / 25)
    }

    func pendingDrills(hasSquad: Bool, now: Date = .now) -> Int {
        guard hasSquad else { return 0 }
        let minutes = max(0, Int(now.timeIntervalSince(lastDrillAt ?? lastSeen) / 60))
        return min(4, minutes / 30)
    }

    @discardableResult
    func claimIdle(teamOverall: Int, squad: [PlayerCard]) -> (coins: Int, drills: Int) {
        let now = Date.now
        let coinPayout = pendingCoins(teamOverall: teamOverall, now: now)
        let drillPayout = pendingDrills(hasSquad: !squad.isEmpty, now: now)
        guard coinPayout > 0 || drillPayout > 0 else { return (0, 0) }
        coins += coinPayout
        let applied = Self.apply(drills: drillPayout, to: squad)
        let drillAnchor = lastDrillAt ?? lastSeen
        lastDrillAt = drillPayout == 4 ? now : drillAnchor.addingTimeInterval(Double(drillPayout * 30 * 60))
        if coinPayout > 0 { lastSeen = now }
        return (coinPayout, applied)
    }

    func registerFriendlyWin() {
        wins += 1
    }

    func registerCupResult(won: Bool) {
        if won {
            wins += 1
            cupWins += 1
            if cupWins >= ClubCup.rounds {
                tournamentTitles += 1
                crownLevel = max(crownLevel, 1)
                cupWins = 0
            }
        } else {
            cupWins = 0
        }
    }

    private static func apply(drills: Int, to squad: [PlayerCard]) -> Int {
        var applied = 0
        var guardrail = 0
        while applied < drills && guardrail < 40 {
            guardrail += 1
            guard let target = squad.filter({ $0.overall < PlayerCard.overallCap }).min(by: { $0.overall < $1.overall }) else {
                break
            }
            target.overall += 1
            applied += 1
        }
        return applied
    }
}

enum ClubCup {
    static let rounds = 3

    static func opponent(for round: Int) -> String {
        switch round {
        case 1: "Northline"
        case 2: "Violet Harbor"
        default: "Iron Gate"
        }
    }

    static func roundTitle(_ round: Int) -> String {
        switch round {
        case 1: "Quarter"
        case 2: "Semi"
        default: "Final"
        }
    }
}

enum FixtureKind: Equatable {
    case friendly
    case cup(round: Int)
}

enum ArenaStore {
    static let container: ModelContainer = {
        let schema = Schema([PlayerCard.self, GameState.self])
        let stored = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        if let container = try? ModelContainer(for: schema, configurations: [stored]) {
            return container
        }
        let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try! ModelContainer(for: schema, configurations: [memory])
    }()
}

enum ArenaBootstrap {
    @MainActor
    static func prepare(context: ModelContext) {
        guard let states = try? context.fetch(FetchDescriptor<GameState>()),
              let cards = try? context.fetch(FetchDescriptor<PlayerCard>()) else { return }
        let state = states.first ?? GameState()
        if states.isEmpty {
            context.insert(state)
        }
        for card in PlayerCard.makeCatalog(excluding: Set(cards.map(\.name))) {
            context.insert(card)
        }
        if !state.lineupPrepared {
            for card in cards {
                let catalogPosition = PlayerCard.knownPosition(for: card.name)
                if card.position.isEmpty || (card.position == "MID" && catalogPosition != "MID") {
                    card.position = catalogPosition
                }
            }
            for card in cards.filter(\.isInTeam).sorted(by: { $0.overall > $1.overall }) {
                LineupSlot.startIfSpace(card, in: cards)
            }
        }
        state.lineupPrepared = true
        try? context.save()
    }
}
