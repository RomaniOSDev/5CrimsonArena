//
//  MatchView.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI
import SwiftData
import Combine

struct MatchView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var states: [GameState]

    @StateObject private var session: MatchSession
    @State private var rewarded = false
    @State private var justCrowned = false
    @State private var confirmingExit = false
    @AccessibilityFocusState private var resultFocused: Bool
    @AccessibilityFocusState private var exitFocused: Bool

    private let kind: FixtureKind

    init(lineup: MatchLineup, kind: FixtureKind) {
        self.kind = kind
        _session = StateObject(wrappedValue: MatchSession(lineup: lineup, kind: kind))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            liveView
                .allowsHitTesting(!session.finished && !confirmingExit)
                .accessibilityHidden(session.finished || confirmingExit)

            if session.finished {
                Color.black.opacity(0.64)
                    .ignoresSafeArea()
                    .transition(.opacity)

                resultView
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            } else if confirmingExit {
                Color.black.opacity(0.66).ignoresSafeArea()
                exitView
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.16) : .spring(duration: 0.42), value: session.finished)
        .hidesTabBar()
        .toolbar(.hidden, for: .tabBar)
        .onChange(of: session.finished) { _, finished in
            if finished { applyReward() }
        }
    }

    private var rival: String {
        if case .cup(let round) = kind { return ClubCup.opponent(for: round) }
        return "Academy Five"
    }

    private var liveView: some View {
        VStack(spacing: 10) {
            GameHUDView(onClose: { confirmingExit = true }) {
                Text(session.clockText)
                    .font(Theme.display(25, relativeTo: .title3).monospacedDigit())
                    .foregroundStyle(Theme.gold)
            }

            HStack {
                Text("YOUR CLUB").frame(maxWidth: .infinity, alignment: .leading)
                Text("\(session.yourScore) – \(session.rivalScore)")
                    .font(Theme.display(29, relativeTo: .title2).monospacedDigit())
                    .foregroundStyle(Theme.silver)
                Text(rival.uppercased()).frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(Theme.muted)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(hex: 0x21131C), in: .rect(cornerRadius: 10))
            .padding(.horizontal, 20)
            .accessibilityElement(children: .combine)

            MatchPitchView(
                critical: session.critical,
                blockedLane: session.blockedLane,
                goal: session.goal,
                lineup: session.lineup,
                frozen: session.finished,
                reduceMotion: reduceMotion || confirmingExit
            )
            .padding(.horizontal, 10)

            VStack(spacing: 8) {
                Text(matchCall)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(session.critical ? Theme.gold : Theme.silver)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 38)
                    .accessibilityAddTraits(session.critical ? .updatesFrequently : [])

                HStack(spacing: 8) {
                    ForEach(ShotLane.allCases) { lane in
                        Button { session.strike(at: lane) } label: {
                            Text(lane.title)
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(ArenaButtonStyle(session.blockedLane == lane ? .chrome : .crimson))
                        .disabled(!session.critical)
                        .accessibilityLabel("Shoot \(lane.title)")
                        .accessibilityValue(session.critical && session.blockedLane == lane ? "Covered" : "")
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .background { AppBackgroundView() }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            if UIApplication.shared.applicationState != .background && !confirmingExit { session.tick() }
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: session.yourScore)
    }

    private var matchCall: String {
        if session.critical {
            return "\(session.lineup.finisher) · \(session.blockedLane.title) covered · \(session.shotSeconds)s"
        }
        return session.banner ?? "Wait for a shot and pick an open lane."
    }

    private var exitView: some View {
        matchPanel {
            VStack(alignment: .leading, spacing: 12) {
                Text("Leave this match?")
                    .font(Theme.display(29, relativeTo: .title2))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($exitFocused)

                Text("This match will end without a result or reward.")
                    .foregroundStyle(Theme.muted)

                Button("Keep playing") { confirmingExit = false }
                    .buttonStyle(.arenaPrimary)

                Button("Leave match", role: .destructive) { dismiss() }
                    .buttonStyle(.arenaSecondary)
            }
            .padding(20)
        }
        .onAppear { exitFocused = true }
        .accessibilityAction(.escape) { confirmingExit = false }
    }

    private var resultView: some View {
        matchPanel {
            ViewThatFits(in: .vertical) {
                resultContent
                ScrollView { resultContent }
            }
        }
        .onAppear {
            applyReward()
            resultFocused = true
        }
    }

    private func matchPanel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .background {
                LinearGradient(
                    colors: [Color(hex: 0x421422), Color(hex: 0x1B1018), Theme.bgColor],
                    startPoint: .topTrailing,
                    endPoint: .bottomLeading
                )
            }
            .clipShape(.rect(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Theme.silver.opacity(0.22))
                    .allowsHitTesting(false)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .accessibilityAddTraits(.isModal)
    }

    private var resultContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(resultTitle.uppercased())
                    .font(Theme.display(46, relativeTo: .largeTitle))
                    .foregroundStyle(Theme.silver)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($resultFocused)
                Spacer(minLength: 0)
                Text(fixtureTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.trailing)
            }

            resultScoreboard

            if case .cup = kind {
                Text(resultLine)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.silver)
            }

            HStack {
                Label("Match reward", systemImage: "star.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.silver)
                Spacer(minLength: 8)
                Text("+\(ArenaFormat.number(coinReward)) Stars")
                    .font(Theme.display(26, relativeTo: .title2).monospacedDigit())
                    .foregroundStyle(Theme.gold)
            }
            .padding(.vertical, 10)
            .accessibilityElement(children: .combine)

            if justCrowned {
                Label("Golden Crown unlocked", systemImage: "crown.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.gold)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.gold.opacity(0.12), in: .rect(cornerRadius: 8))
            }

            Button(kind == .friendly ? "Back to Club" : "Back to Cup") { dismiss() }
                .buttonStyle(.arenaPrimary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var resultScoreboard: some View {
        HStack(alignment: .top, spacing: 0) {
            scoreboardTeam("Your Club", score: session.yourScore, kit: Theme.accentRed)
            scoreboardTeam(rival, score: session.rivalScore, kit: Theme.silver)
        }
        .background {
            Image(.buttonChrome)
                .resizable()
                .accessibilityHidden(true)
        }
        .clipShape(.rect(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Theme.silver.opacity(0.26))
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Final score. Your Club \(session.yourScore), \(rival) \(session.rivalScore)")
    }

    private func scoreboardTeam(_ team: String, score: Int, kit: Color) -> some View {
        VStack(spacing: 5) {
            Image(systemName: "tshirt.fill")
                .font(.headline)
                .foregroundStyle(kit)
                .accessibilityHidden(true)
            Text("\(score)")
                .font(Theme.display(76, relativeTo: .largeTitle).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            Text(team)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.silver)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 13)
        .padding(.horizontal, 8)
        .background(alignment: .top) {
            Rectangle()
                .fill(kit.opacity(0.85))
                .frame(height: 3)
        }
    }

    private var fixtureTitle: String {
        if case .cup(let round) = kind {
            return "Club Cup · \(ClubCup.roundTitle(round))"
        }
        return "Friendly"
    }

    private var resultTitle: String {
        if session.won { return "Victory" }
        return session.yourScore == session.rivalScore ? "Draw" : "Defeat"
    }

    private var coinReward: Int {
        let base: Int
        if session.won {
            base = 140 + session.lineup.strength / 12
        } else if session.yourScore == session.rivalScore {
            base = 60
        } else {
            base = 30
        }
        if case .cup(let round) = kind {
            return base + round * 80
        }
        return base
    }

    private var resultLine: String {
        guard case .cup(let round) = kind else { return "" }
        if session.won, round >= ClubCup.rounds { return "Club Cup won" }
        if session.won { return "Through to the next round" }
        return "Knocked out of the Cup"
    }

    private func applyReward() {
        guard !rewarded, let state = states.first else { return }
        rewarded = true
        let hadCrown = state.holdsCrown
        switch kind {
        case .friendly:
            if session.won { state.registerFriendlyWin() }
        case .cup:
            state.registerCupResult(won: session.won)
        }
        state.coins += coinReward
        justCrowned = !hadCrown && state.holdsCrown
        try? context.save()
    }
}

enum ShotLane: String, CaseIterable, Identifiable {
    case left, center, right

    var id: Self { self }
    var title: String { rawValue.capitalized }

    var x: CGFloat {
        switch self {
        case .left: 0.39
        case .center: 0.50
        case .right: 0.61
        }
    }
}

struct MatchGoal {
    static let duration = 1.85
    static let flightDuration = 0.39

    let homeScored: Bool
    let lane: ShotLane
    let setPiece: Bool
    var keeperLane: ShotLane = .center
    let startedAt = Date.now
}

final class MatchSession: ObservableObject {
    @Published private(set) var secondsLeft = 40
    @Published private(set) var yourScore = 0
    @Published private(set) var rivalScore = 0
    @Published private(set) var finished = false
    @Published private(set) var banner: String?
    @Published private(set) var blockedLane: ShotLane = .center
    @Published private(set) var goal: MatchGoal?
    @Published private(set) var shotSeconds = 0

    let lineup: MatchLineup
    private let round: Int
    private let criticalMoments: Set<Int> = [33, 23, 14, 6]
    private let passiveMoments: Set<Int> = [27, 17, 9]

    init(lineup: MatchLineup, kind: FixtureKind) {
        self.lineup = lineup
        if case .cup(let round) = kind {
            self.round = round
        } else {
            self.round = 0
        }
    }

    var critical: Bool { shotSeconds > 0 }
    var won: Bool { yourScore > rivalScore }
    var clockText: String { String(format: "0:%02d", secondsLeft) }

    func strike(at lane: ShotLane) {
        guard critical, !finished else { return }
        shotSeconds = 0
        if lane == blockedLane {
            banner = "Saved by the keeper"
        } else {
            goal = MatchGoal(homeScored: true, lane: lane, setPiece: true, keeperLane: blockedLane)
            yourScore += 1
            banner = "Goal · \(lineup.finisher)"
        }
    }

    func tick() {
        guard !finished else { return }
        secondsLeft -= 1
        if critical {
            shotSeconds -= 1
            if !critical { banner = "Shot window closed" }
        }

        if criticalMoments.contains(secondsLeft) {
            blockedLane = ShotLane.allCases.randomElement() ?? .center
            shotSeconds = round == ClubCup.rounds ? 3 : 4
            banner = nil
        }

        if passiveMoments.contains(secondsLeft) {
            let attack = 14 + lineup.strength / 15
            let defense = ([LineupSlot.keeper, .leftBack, .rightBack]
                .compactMap { lineup.ratings[$0] }.reduce(0, +)) / 13
            let rivalThreat = max(14, 26 + round * 8 - defense)
            let roll = Int.random(in: 0..<100)
            if roll < attack {
                goal = MatchGoal(homeScored: true, lane: .center, setPiece: false)
                yourScore += 1
                banner = "Goal from open play"
            } else if roll < attack + rivalThreat {
                goal = MatchGoal(homeScored: false, lane: .center, setPiece: false)
                rivalScore += 1
                banner = "Rival scores"
            }
        }

        if secondsLeft == 0 { finished = true }
    }
}
