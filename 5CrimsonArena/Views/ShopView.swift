//
//  ShopView.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI
import SwiftData

struct ShopView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \PlayerCard.price, order: .forward) private var cards: [PlayerCard]
    @Query private var states: [GameState]
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var role: PlayerRole?

    init(initialRole: PlayerRole? = nil) {
        _role = State(initialValue: initialRole)
    }

    private var state: GameState? { states.first }
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14), count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    private var visibleCards: [PlayerCard] {
        role.map { selected in cards.filter { $0.position == selected.rawValue } } ?? cards
    }

    var body: some View {
        ZStack {
            AppBackgroundView()

            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    Menu {
                        Button("All positions", action: { role = nil })
                        ForEach(PlayerRole.allCases, id: \.self) { position in
                            Button(position.title) { role = position }
                        }
                    } label: {
                        HStack {
                            Label(role?.title ?? "All positions", systemImage: "line.3.horizontal.decrease")
                            Spacer()
                            Text("\(visibleCards.count) cards").foregroundStyle(Theme.muted)
                            Image(systemName: "chevron.down")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.silver)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 46)
                        .background {
                            Image(.buttonChrome).resizable().clipShape(.rect(cornerRadius: 10))
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityHint("Filter player cards by position")

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(visibleCards) { card in
                            ShopCard(card: card, coins: state?.coins ?? 0) {
                                buy(card)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
            .clearScrollBackground()
        }
        .navigationTitle("Shop")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                StarBalanceLabel(stars: state?.coins ?? 0)
            }
        }
        .transparentScreenChrome()
    }

    private func buy(_ card: PlayerCard) {
        guard let state, !card.isInTeam, state.coins >= card.price else { return }
        let owned = cards.filter(\.isInTeam)
        if owned.isEmpty {
            state.lastSeen = .now
            state.lastDrillAt = state.lastSeen
        }
        state.coins -= card.price
        card.isInTeam = true
        LineupSlot.startIfSpace(card, in: cards)
        try? context.save()
    }
}

private struct ShopCard: View {
    let card: PlayerCard
    let coins: Int
    let buy: () -> Void

    private var canBuy: Bool { !card.isInTeam && coins >= card.price }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(card.tier.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tierColor)
                Spacer(minLength: 8)
                Text("F")
                    .font(.title3.weight(.black))
                    .foregroundStyle(Theme.accentRed)
                    .accessibilityHidden(true)
            }

            JerseyIcon(number: nil, color: tierColor)
                .frame(height: 52)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)

            Text("\(card.overall) OVR")
                .font(Theme.display(30).monospacedDigit())
                .foregroundStyle(Theme.silver)

            Text("\(card.name) · \(card.position)")
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.silver)
                .lineLimit(2, reservesSpace: true)
                .fixedSize(horizontal: false, vertical: true)

            Text("\(ArenaFormat.number(card.price)) stars")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(Theme.gold)

            if card.isInTeam {
                Text(card.lineupSlot == nil ? "On bench" : "Starting")
                    .font(.headline)
                    .foregroundStyle(Theme.gold)
                    .frame(maxWidth: .infinity, minHeight: 50)
            } else {
                Button(canBuy ? "Sign player" : "Need stars", action: buy)
                    .buttonStyle(.arenaPrimary)
                    .disabled(!canBuy)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 10, y: 6)
    }

    private var tierColor: Color {
        switch card.tier {
        case .silver: Theme.silver
        case .gold, .chrome: Theme.gold
        }
    }

    private var cardFill: LinearGradient {
        switch card.tier {
        case .silver:
            LinearGradient(colors: [Theme.silver.opacity(0.22), Theme.bgColor], startPoint: .top, endPoint: .bottom)
        case .gold:
            LinearGradient(colors: [Theme.gold.opacity(0.38), Theme.bgColor], startPoint: .top, endPoint: .bottom)
        case .chrome:
            LinearGradient(
                colors: [Theme.silver.opacity(0.55), Theme.bgColor, Theme.accentRed.opacity(0.28)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}
