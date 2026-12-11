//
//  TournamentView.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI
import SwiftData

struct TournamentView: View {
    @Environment(\.arenaSection) private var section
    @EnvironmentObject private var tabBar: TabBarVisibility
    @Query private var cards: [PlayerCard]
    @Query private var states: [GameState]

    @State private var playing = false
    @State private var activeRound = 1

    private var state: GameState? { states.first }
    private var lineup: MatchLineup { MatchLineup(cards: cards) }
    private var nextRound: Int { min(ClubCup.rounds, (state?.cupWins ?? 0) + 1) }

    var body: some View {
        ZStack {
            AppBackgroundView()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Win three rounds in a row. A loss or a draw sends the club out of the cup. The golden crown is the prize.")
                        .font(.body)
                        .foregroundStyle(Theme.silver)
                        .fixedSize(horizontal: false, vertical: true)

                    ForEach(1...ClubCup.rounds, id: \.self) { round in
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(ClubCup.roundTitle(round))
                                    .font(.headline)
                                    .foregroundStyle(Theme.silver)
                                Text("vs \(ClubCup.opponent(for: round))")
                                    .font(.body)
                                    .foregroundStyle(Theme.silver)
                            }
                            Spacer(minLength: 12)
                            Text(status(for: round))
                                .font(.headline)
                                .foregroundStyle(status(for: round) == "Next" ? Theme.gold : Theme.silver)
                        }
                        .accessibilityElement(children: .combine)
                    }

                    if lineup.count == 0 {
                        Text("Put at least one signed player in your starting lineup.")
                            .font(.body)
                            .foregroundStyle(Theme.silver)
                            .fixedSize(horizontal: false, vertical: true)
                        Button { section.wrappedValue = .squad } label: {
                            Text("Manage squad")
                        }
                        .buttonStyle(.arenaSecondary)
                    } else {
                        Button {
                            activeRound = nextRound
                            playing = true
                        } label: {
                            Text("Kick off · \(ClubCup.roundTitle(nextRound))")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.arenaPrimary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
            .clearScrollBackground()
        }
        .navigationTitle("Club Cup")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .transparentScreenChrome()
        .fullScreenCover(isPresented: $playing) {
            MatchView(lineup: lineup, kind: .cup(round: activeRound))
                .environmentObject(tabBar)
        }
    }

    private func status(for round: Int) -> String {
        let wins = state?.cupWins ?? 0
        if wins >= round { return "Won" }
        if wins + 1 == round { return "Next" }
        return "Waiting"
    }
}
