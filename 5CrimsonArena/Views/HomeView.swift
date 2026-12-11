//
//  HomeView.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI
import SwiftData
import Combine

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.arenaSection) private var section
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var tabBar: TabBarVisibility
    @Query private var cards: [PlayerCard]
    @Query private var states: [GameState]

    @State private var coinPayout = 0
    @State private var drillPayout = 0
    @State private var playing = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var state: GameState? { states.first }
    private var roster: [PlayerCard] {
        cards.filter(\.isInTeam).sorted { $0.overall > $1.overall }
    }
    private var teamOverall: Int { roster.reduce(0) { $0 + $1.overall } }
    private var lineup: MatchLineup { MatchLineup(cards: cards) }
    private var cupWins: Int { state?.cupWins ?? 0 }
    private var crowned: Bool { state?.holdsCrown == true }

    var body: some View {
        ZStack {
            AppBackgroundView()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    cupBoard
                    if typeSize.isAccessibilitySize {
                        VStack(spacing: 12) { quickActions }
                    } else {
                        HStack(alignment: .top, spacing: 12) { quickActions }
                    }
                    trainingBlock
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
            .clearScrollBackground()
        }
        .navigationTitle("Club")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                StarBalanceLabel(stars: state?.coins ?? 0)
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape.fill")
                }
                .buttonStyle(ArenaButtonStyle(.chrome, layout: .compact))
                .accessibilityLabel("Settings")
            }
        }
        .transparentScreenChrome()
        .fullScreenCover(isPresented: $playing) {
            MatchView(lineup: lineup, kind: .friendly)
                .environmentObject(tabBar)
        }
        .onAppear {
            refreshPayout()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshPayout() }
        }
        .onChange(of: teamOverall) { _, _ in
            refreshPayout()
        }
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in
            refreshPayout()
        }
    }

    private var cupBoard: some View {
        VStack(alignment: .leading, spacing: 0) {
            ClubArtwork(resource: .clubCupArt, ratio: 1.80)
                .overlay(alignment: .leading) {
                    if !typeSize.isAccessibilitySize {
                        cupTitle
                            .frame(maxWidth: 170, alignment: .leading)
                            .padding(.leading, 16)
                    }
                }

            VStack(alignment: .leading, spacing: 11) {
                if typeSize.isAccessibilitySize { cupTitle }
                HStack(spacing: 5) {
                    ForEach(1...ClubCup.rounds, id: \.self) { round in
                        Capsule()
                            .fill(crowned || cupWins >= round ? Theme.gold : Theme.silver.opacity(0.23))
                            .frame(height: 4)
                    }
                }
                .accessibilityHidden(true)

                NavigationLink {
                    TournamentView()
                } label: {
                    Label("Enter Club Cup", systemImage: "trophy.fill")
                }
                .buttonStyle(.arenaPrimary)
            }
            .padding(13)
        }
        .background(Color(hex: 0x1A1018))
        .clipShape(.rect(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Theme.silver.opacity(0.18))
                .allowsHitTesting(false)
        }
    }

    private var cupTitle: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(crowned ? "GOLDEN CROWN" : "ROAD TO THE CROWN")
                .font(Theme.display(36, relativeTo: .largeTitle))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(crowned ? "Crown secured" : "\(cupWins)/\(ClubCup.rounds) cup wins")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.gold)
        }
    }

    @ViewBuilder
    private var quickActions: some View {
        hubTile("Squad", subtitle: "\(lineup.count)/5 starters", art: .clubSquadArt) {
            section.wrappedValue = .squad
        }
        hubTile("Friendly", subtitle: "vs Academy Five", art: .clubKickoffArt) { playing = true }
    }

    private func hubTile(
        _ title: String, subtitle: String, art: ImageResource, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                ClubArtwork(resource: art, ratio: typeSize.isAccessibilitySize ? 2.6 : 1.85)
                HStack(spacing: 6) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(Theme.display(24, relativeTo: .title2))
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.gold)
                        .accessibilityHidden(true)
                }
                .padding(10)
            }
        }
        .buttonStyle(ArenaHubTileStyle())
    }

    private var trainingBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Training payout", systemImage: "figure.run")
                .font(Theme.display(26, relativeTo: .title2))
                .accessibilityAddTraits(.isHeader)

            if coinPayout > 0 || drillPayout > 0 {
                Text(payoutLine)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                Button(claimTitle) { claim() }
                    .buttonStyle(.arenaSecondary)
            } else if roster.isEmpty {
                Text("Sign a player to start earning Stars.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
                Button("Scout Players") { section.wrappedValue = .shop }
                    .buttonStyle(.arenaSecondary)
            } else {
                Text("Training is running. Come back for Stars and drills.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(hex: 0x1A1018), in: .rect(cornerRadius: 14))
    }

    private var claimTitle: String {
        if coinPayout == 0 { return "Claim Drills" }
        return drillPayout > 0 ? "Claim Stars and Drills" : "Claim Stars"
    }

    private var payoutLine: String {
        switch (coinPayout, drillPayout) {
        case (let coins, 0):
            return "\(ArenaFormat.number(coins)) stars are ready."
        case (0, 1):
            return "1 drill is ready. It raises the weakest player."
        case (0, let drills):
            return "\(drills) drills are ready. They raise the weakest players."
        case (let coins, 1):
            return "\(ArenaFormat.number(coins)) stars and 1 drill are ready."
        case (let coins, let drills):
            return "\(ArenaFormat.number(coins)) stars and \(drills) drills are ready."
        }
    }

    private func refreshPayout() {
        coinPayout = state?.pendingCoins(teamOverall: teamOverall) ?? 0
        drillPayout = state?.pendingDrills(hasSquad: !roster.isEmpty) ?? 0
    }

    private func claim() {
        guard let state else { return }
        state.claimIdle(teamOverall: teamOverall, squad: roster)
        try? context.save()
        refreshPayout()
    }
}

private struct ArenaHubTileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.silver)
            .background {
                Image(.buttonChrome)
                    .resizable()
                    .accessibilityHidden(true)
            }
            .opacity(configuration.isPressed ? 0.76 : 1)
            .clipShape(.rect(cornerRadius: 12))
            .contentShape(.rect(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Theme.silver.opacity(0.21))
                    .allowsHitTesting(false)
            }
    }
}
