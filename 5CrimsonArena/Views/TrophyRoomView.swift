//
//  TrophyRoomView.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI
import SwiftData

struct TrophyRoomView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var states: [GameState]
    @State private var pulse = false

    private var state: GameState? { states.first }
    private var cupWins: Int { state?.cupWins ?? 0 }
    private var crowned: Bool { state?.holdsCrown ?? false }
    private var progress: Double {
        crowned ? 1 : min(1, Double(cupWins) / Double(ClubCup.rounds))
    }

    var body: some View {
        ZStack {
            AppBackgroundView()

            ScrollView {
                VStack(spacing: 18) {
                    TrophyMark(crowned: crowned)
                        .scaleEffect(crowned && pulse ? 1.04 : 1)
                        .shadow(
                            color: (crowned ? Theme.gold : Theme.silver).opacity(crowned && pulse ? 0.55 : 0.2),
                            radius: 16,
                            y: 8
                        )

                    Text(crowned ? "Golden Crown" : "Silver Cup")
                        .font(.title.weight(.bold))
                        .foregroundStyle(crowned ? Theme.gold : Theme.silver)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(crowned ? "The crown is yours." : "Path to the crown")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Theme.silver)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.silver.opacity(0.18))
                                Capsule()
                                    .fill(crowned ? Theme.gold : Theme.accentRed)
                                    .frame(width: max(8, geo.size.width * progress))
                            }
                        }
                        .frame(height: 12)
                        .accessibilityLabel(crowned ? "Golden Crown secured" : "\(cupWins) of \(ClubCup.rounds) cup wins")
                        Text(crowned ? "Crown secured" : "\(cupWins) of \(ClubCup.rounds) cup wins")
                            .font(.body.monospacedDigit())
                            .foregroundStyle(Theme.silver)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 16) {
                        milestone(
                            done: true,
                            title: "Silver Cup",
                            detail: "Yours from the first whistle."
                        )
                        milestone(
                            done: crowned,
                            title: "Club Cup",
                            detail: "Win three rounds in a row."
                        )
                        milestone(
                            done: crowned,
                            title: "Golden Crown",
                            detail: "Awarded when the club cup is won."
                        )
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
            .clearScrollBackground()
        }
        .navigationTitle("Trophy Room")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .transparentScreenChrome()
        .onAppear {
            guard crowned, !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private func milestone(done: Bool, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(done ? Theme.gold : Theme.silver)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.silver)
                Text(detail)
                    .font(.body)
                    .foregroundStyle(Theme.silver)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
