import SwiftUI
import SwiftData

struct SquadView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.arenaSection) private var section
    @Query private var cards: [PlayerCard]
    @State private var editing: LineupSlot?

    private var lineup: MatchLineup { MatchLineup(cards: cards) }
    private var bench: [PlayerCard] {
        cards.filter { $0.isInTeam && $0.lineupSlot == nil }.sorted { $0.overall > $1.overall }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text("\(lineup.count)/5 starters")
                        .font(.headline)
                    Spacer()
                    Text("\(lineup.strength) strength")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.gold)
                }
                teamSheet
                Text("Tap a position to assign a player. Academy players cover open positions in matches.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)

                VStack(alignment: .leading, spacing: 0) {
                    Text("Bench")
                        .font(.title2.weight(.bold))
                        .padding(.bottom, 10)
                    if bench.isEmpty {
                        Text("Reserve players appear here.")
                            .foregroundStyle(Theme.muted)
                    }
                    ForEach(bench) { player in
                        Divider()
                        playerRow(player)
                            .padding(.vertical, 12)
                    }
                }

                Button { section.wrappedValue = .shop } label: {
                    Label("Scout players", systemImage: "rectangle.stack")
                }
                .buttonStyle(.arenaSecondary)
            }
            .padding(20)
        }
        .background { AppBackgroundView() }
        .navigationTitle("Squad")
        .sheet(item: $editing) { slot in
            LineupPicker(slot: slot, cards: cards) { player in
                assign(player, to: slot)
            }
        }
    }

    private var teamSheet: some View {
        VStack(spacing: 9) {
            position(.striker)
            position(.midfield)
            HStack(spacing: 16) {
                position(.leftBack)
                position(.rightBack)
            }
            position(.keeper)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background {
            TacticalPitch()
                .accessibilityHidden(true)
        }
        .clipShape(.rect(cornerRadius: 14))
    }

    private func position(_ slot: LineupSlot) -> some View {
        let player = slot.player(in: cards)
        return Button { editing = slot } label: {
            VStack(spacing: 2) {
                if let player {
                    JerseyIcon(number: player.overall, color: Theme.accentRed)
                        .frame(width: 42, height: 34)
                } else {
                    Image(systemName: "plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 42, height: 34)
                }
                Text(player?.name ?? slot.position)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(Theme.silver)
            .frame(width: 108)
            .frame(minHeight: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(ArenaButtonStyle(.chrome, layout: .compact))
        .accessibilityLabel("\(slot.title), \(player.map { "\($0.name), \($0.overall) OVR" } ?? "open")")
    }

    private func playerRow(_ player: PlayerCard) -> some View {
        HStack(spacing: 10) {
            Text(player.position)
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.muted)
                .frame(minWidth: 32, alignment: .leading)
            Text(player.name)
            Spacer()
            Text("\(player.overall) OVR")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(Theme.gold)
        }
        .accessibilityElement(children: .combine)
    }

    private func assign(_ player: PlayerCard?, to slot: LineupSlot) {
        let current = slot.player(in: cards)
        if current?.id != player?.id {
            current?.lineupSlot = player?.lineupSlot
            player?.lineupSlot = slot.rawValue
            try? context.save()
        }
        editing = nil
    }
}

private struct LineupPicker: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    let slot: LineupSlot
    let cards: [PlayerCard]
    let assign: (PlayerCard?) -> Void

    private var starter: PlayerCard? { slot.player(in: cards) }
    private var eligible: [PlayerCard] {
        cards.filter { $0.isInTeam && $0.position == slot.position }
            .sorted { $0.overall > $1.overall }
    }
    private var prospects: [PlayerCard] {
        cards.filter { !$0.isInTeam && $0.position == slot.position }
            .sorted { $0.price < $1.price }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Done") { dismiss() }
                        .buttonStyle(ArenaButtonStyle(.chrome, layout: .compact))
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.leading, 8)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 8)

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        roleHeader
                        if !eligible.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                sectionTitle("Your players")
                                ForEach(eligible) { player in
                                    let selected = player.id == starter?.id
                                    Button { assign(player) } label: {
                                        HStack(spacing: 8) {
                                            playerDetails(player, detail: assignmentLabel(for: player))
                                            if selected {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .foregroundStyle(Theme.gold)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                    }
                                    .buttonStyle(selected ? .arenaPrimary : .arenaSecondary)
                                    .accessibilityAddTraits(selected ? .isSelected : [])
                                }

                                if starter != nil {
                                    Button("Move starter to bench") { assign(nil) }
                                        .buttonStyle(.arenaSecondary)
                                }
                            }
                        }

                        if !prospects.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                sectionTitle("Scouting shortlist")
                                ForEach(prospects.prefix(3)) { player in
                                    playerDetails(player, detail: player.tier.title, showPrice: true)
                                        .padding(10)
                                        .background(Color(hex: 0x21141E), in: .rect(cornerRadius: 9))
                                        .accessibilityElement(children: .combine)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
                }
                .scrollBounceBehavior(.basedOnSize)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !prospects.isEmpty {
                        NavigationLink {
                            ShopView(initialRole: slot.role)
                        } label: {
                            Label("Scout \(slot.role.title)", systemImage: "rectangle.stack")
                        }
                        .buttonStyle(.arenaPrimary)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Theme.bgColor)
                    }
                }
            }
            .background { AppBackgroundView() }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var roleHeader: some View {
        VStack(alignment: .leading, spacing: 0) {
            ClubArtwork(resource: .clubSquadArt, ratio: 2.65)
                .overlay(alignment: .leading) {
                    if !typeSize.isAccessibilitySize {
                        roleName
                            .frame(maxWidth: 160, alignment: .leading)
                            .padding(.horizontal, 12)
                    }
                }

            VStack(alignment: .leading, spacing: 6) {
                if typeSize.isAccessibilitySize { roleName }
                Text(starter.map { "Starter: \($0.name)" } ?? "Open position · Academy cover")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                Text(slot.role.matchContribution)
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
        .background(Color(hex: 0x1A1018), in: .rect(cornerRadius: 14))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var roleName: some View {
        Text(slot.title.uppercased())
            .font(Theme.display(36, relativeTo: .largeTitle))
            .foregroundStyle(.white)
            .accessibilityAddTraits(.isHeader)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(Theme.display(26, relativeTo: .title2))
            .foregroundStyle(Theme.silver)
            .accessibilityAddTraits(.isHeader)
    }

    private func playerDetails(_ player: PlayerCard, detail: String, showPrice: Bool = false) -> some View {
        HStack(alignment: .center, spacing: 10) {
            JerseyIcon(number: nil, color: player.tier == .silver ? Theme.silver : Theme.gold)
                .frame(width: 23, height: 22)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(player.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.silver)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(player.overall) OVR")
                    .font(Theme.display(20, relativeTo: .headline).monospacedDigit())
                    .foregroundStyle(Theme.silver)
                if showPrice {
                    Label(ArenaFormat.number(player.price), systemImage: "star.fill")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.gold)
                        .accessibilityLabel("\(player.price) stars")
                }
            }
        }
        .multilineTextAlignment(.leading)
    }

    private func assignmentLabel(for player: PlayerCard) -> String {
        guard let number = player.lineupSlot, let assigned = LineupSlot(rawValue: number) else { return "On bench" }
        return assigned == slot ? "Current starter" : assigned.title
    }
}

private struct TacticalPitch: View {
    var body: some View {
        Canvas { context, size in
            let field = CGRect(origin: .zero, size: size).insetBy(dx: 14, dy: 12)
            let grass = Color(hex: 0x122E29)
            let line = Color(hex: 0x57877B)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(grass))
            for index in 0..<8 where index.isMultiple(of: 2) {
                let stripe = CGRect(x: field.minX, y: field.minY + field.height * CGFloat(index) / 8,
                                    width: field.width, height: field.height / 8)
                context.fill(Path(stripe), with: .color(.white.opacity(0.04)))
            }
            var marks = Path(field)
            marks.move(to: CGPoint(x: field.minX, y: field.midY))
            marks.addLine(to: CGPoint(x: field.maxX, y: field.midY))
            marks.addEllipse(in: CGRect(x: field.midX - 30, y: field.midY - 30, width: 60, height: 60))
            for y in [field.minY, field.maxY - 36] {
                marks.addRect(CGRect(x: field.midX - field.width / 4, y: y, width: field.width / 2, height: 36))
            }
            context.stroke(marks, with: .color(line), lineWidth: 1)
        }
    }
}

struct JerseyIcon: View {
    let number: Int?
    let color: Color

    var body: some View {
        JerseyShape()
            .fill(color)
            .overlay(alignment: .center) {
                if let number {
                    Text("\(number)")
                        .font(.caption.weight(.black).monospacedDigit())
                        .foregroundStyle(.white)
                        .offset(y: 2)
                }
            }
            .aspectRatio(1.24, contentMode: .fit)
    }
}

struct JerseyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let points: [(CGFloat, CGFloat)] = [
            (0.30, 0.06), (0.40, 0.02), (0.50, 0.13), (0.60, 0.02), (0.70, 0.06),
            (1, 0.29), (0.87, 0.51), (0.75, 0.43), (0.75, 0.98), (0.25, 0.98),
            (0.25, 0.43), (0.13, 0.51), (0, 0.29)
        ]
        var path = Path()
        for (index, point) in points.enumerated() {
            let vertex = CGPoint(x: rect.minX + point.0 * rect.width, y: rect.minY + point.1 * rect.height)
            if index == 0 { path.move(to: vertex) } else { path.addLine(to: vertex) }
        }
        path.closeSubpath()
        return path
    }
}
