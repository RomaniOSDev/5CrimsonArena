//
//  TrainingView.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI
import SwiftData

struct TrainingView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.arenaSection) private var section
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var cards: [PlayerCard]
    @Query private var states: [GameState]
    @State private var saveFailed = false

    private var state: GameState? { states.first }
    private var roster: [PlayerCard] {
        cards.filter(\.isInTeam).sorted { lhs, rhs in
            lhs.overall == rhs.overall ? lhs.name < rhs.name : lhs.overall > rhs.overall
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                trainingGround

                if roster.isEmpty {
                    emptyRoster
                } else {
                    freeDrills
                    Text("Player Training")
                        .font(Theme.display(28, relativeTo: .title2))
                        .accessibilityAddTraits(.isHeader)

                    LazyVStack(spacing: 12) {
                        ForEach(roster) { player in
                            playerCard(player)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background { AppBackgroundView() }
        .navigationTitle("Train")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                StarBalanceLabel(stars: state?.coins ?? 0)
            }
        }
        .alert("Training could not be saved", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your Stars and player rating have been restored.")
        }
    }

    private var trainingGround: some View {
        VStack(alignment: .leading, spacing: 0) {
            ClubArtwork(resource: .clubTrainingArt, ratio: 1.75)
                .overlay(alignment: .leading) {
                    if !typeSize.isAccessibilitySize {
                        groundTitle
                            .frame(maxWidth: 157, alignment: .leading)
                            .padding(.leading, 14)
                    }
                }

            VStack(alignment: .leading, spacing: 6) {
                if typeSize.isAccessibilitySize { groundTitle }
                Text("Spend Stars to raise any signed player’s rating by 1 OVR.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
        .background(Color(hex: 0x1A1018))
        .clipShape(.rect(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Theme.silver.opacity(0.20))
                .allowsHitTesting(false)
        }
    }

    private var groundTitle: some View {
        Text("TRAINING GROUND")
            .font(Theme.display(38, relativeTo: .largeTitle))
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    private var emptyRoster: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Sign your first player")
                .font(Theme.display(26, relativeTo: .title2))
                .accessibilityAddTraits(.isHeader)
            Text("Your squad can train and earn free drills once a player joins.")
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
            Button { section.wrappedValue = .shop } label: {
                Label("Scout Players", systemImage: "rectangle.stack")
            }
            .buttonStyle(.arenaPrimary)
        }
        .padding(12)
        .background(Color(hex: 0x1A1018), in: .rect(cornerRadius: 12))
    }

    private var freeDrills: some View {
        TimelineView(.periodic(from: .now, by: 30)) { timeline in
            let drills = state?.pendingDrills(hasSquad: !roster.isEmpty, now: timeline.date) ?? 0
            let title = switch drills {
            case 0: "Free drills are building up"
            case 1: "1 free drill ready"
            default: "\(drills) free drills ready"
            }

            Button { section.wrappedValue = .club } label: {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(Theme.gold)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .multilineTextAlignment(.leading)
                        Text(drills > 0 ? "Claim in Club" : "Drills boost the lowest-rated players.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.gold)
                        .accessibilityHidden(true)
                }
                .padding(4)
            }
            .buttonStyle(.arenaSecondary)
            .accessibilityHint("Opens the Club screen")
        }
    }

    private func playerCard(_ player: PlayerCard) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                JerseyIcon(number: nil, color: player.lineupSlot == nil ? Theme.silver : Theme.accentRed)
                    .frame(width: 29, height: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(player.name)
                        .font(Theme.display(24, relativeTo: .title2))
                        .accessibilityAddTraits(.isHeader)
                    Text("\(player.position) · \(player.lineupSlot == nil ? "Bench" : "Starting")")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                if !typeSize.isAccessibilitySize {
                    rating(player)
                }
            }

            if typeSize.isAccessibilitySize {
                rating(player)
            }
            if player.canTrain {
                trainControl(for: player)
            }
        }
        .foregroundStyle(Theme.silver)
        .padding(12)
        .background(Color(hex: 0x1A1018), in: .rect(cornerRadius: 12))
    }

    private func rating(_ player: PlayerCard) -> some View {
        Group {
            if player.canTrain {
                HStack(spacing: 6) {
                    Text("\(player.overall)")
                        .contentTransition(.numericText())
                    Image(systemName: "arrow.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.muted)
                    Text("\(player.overall + 1)")
                        .foregroundStyle(Theme.gold)
                    Text("OVR")
                        .font(.caption.weight(.semibold))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Rating: \(player.overall). After training: \(player.overall + 1).")
            } else {
                Text("\(player.overall) MAX OVR")
                    .foregroundStyle(Theme.gold)
            }
        }
        .font(Theme.display(26, relativeTo: .title2).monospacedDigit())
    }

    private func trainControl(for player: PlayerCard) -> some View {
        let cost = player.trainCost
        let shortfall = max(0, cost - (state?.coins ?? 0))
        return Button {
            train(player)
        } label: {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    Text(shortfall == 0 ? "Train" : "Need \(ArenaFormat.number(shortfall)) more")
                    Spacer(minLength: 8)
                    trainingCost(cost)
                }
                VStack(spacing: 4) {
                    Text(shortfall == 0 ? "Train" : "Need \(ArenaFormat.number(shortfall)) more")
                    trainingCost(cost)
                }
            }
            .padding(.horizontal, 3)
        }
        .buttonStyle(.arenaPrimary)
        .disabled(state == nil || shortfall > 0)
        .accessibilityLabel("Train \(player.name) for \(ArenaFormat.number(cost)) stars")
        .accessibilityValue(shortfall > 0 ? "\(shortfall) more stars needed" : "")
    }

    private func trainingCost(_ cost: Int) -> some View {
        Label(ArenaFormat.number(cost), systemImage: "star.fill")
            .monospacedDigit()
            .foregroundStyle(Theme.gold)
    }

    private func train(_ player: PlayerCard) {
        guard let state, player.isInTeam, player.canTrain, state.coins >= player.trainCost else { return }
        let cost = player.trainCost
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
            state.coins -= cost
            player.overall += 1
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            saveFailed = true
        }
    }
}
