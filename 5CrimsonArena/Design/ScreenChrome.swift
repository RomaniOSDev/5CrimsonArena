//
//  ScreenChrome.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import Combine
import SwiftUI

enum ArenaSection: String, CaseIterable {
    case club
    case squad
    case train
    case shop
    case trophies

    var title: String { rawValue.capitalized }

    var icon: String {
        switch self {
        case .club: "sportscourt.fill"
        case .squad: "person.3.fill"
        case .train: "figure.run"
        case .shop: "rectangle.stack.fill"
        case .trophies: "trophy.fill"
        }
    }
}

private struct ArenaSectionKey: EnvironmentKey {
    static let defaultValue: Binding<ArenaSection> = .constant(.club)
}

extension EnvironmentValues {
    var arenaSection: Binding<ArenaSection> {
        get { self[ArenaSectionKey.self] }
        set { self[ArenaSectionKey.self] = newValue }
    }
}

final class TabBarVisibility: ObservableObject {
    @Published var hiddenCount = 0
    var isHidden: Bool { hiddenCount > 0 }
}

extension View {
    func clearScrollBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(Color.clear)
    }

    func transparentScreenChrome() -> some View {
        background(Color.clear)
    }

    func hidesTabBar() -> some View {
        modifier(HidesTabBarModifier())
    }
}

private struct HidesTabBarModifier: ViewModifier {
    @EnvironmentObject private var visibility: TabBarVisibility

    func body(content: Content) -> some View {
        content
            .onAppear { visibility.hiddenCount += 1 }
            .onDisappear { visibility.hiddenCount = max(0, visibility.hiddenCount - 1) }
    }
}

struct ArenaButtonStyle: ButtonStyle {
    enum Material {
        case crimson
        case chrome
    }

    enum Layout {
        case fullWidth
        case compact
        case tile
    }

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let material: Material
    var layout: Layout = .fullWidth

    init(_ material: Material, layout: Layout = .fullWidth) {
        self.material = material
        self.layout = layout
    }

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && isEnabled
        let bright = material == .crimson && isEnabled
        let outline = RoundedRectangle(cornerRadius: layout == .fullWidth ? 11 : 8)

        configuration.label
            .font(layout == .fullWidth ? .headline : .subheadline.weight(.semibold))
            .foregroundStyle(isEnabled ? Color.white : Theme.muted.opacity(0.82))
            .multilineTextAlignment(.center)
            .padding(.horizontal, layout == .fullWidth ? 10 : 4)
            .padding(.vertical, layout == .tile ? 4 : 6)
            .frame(
                minWidth: 44,
                maxWidth: layout == .compact ? nil : .infinity,
                minHeight: layout == .fullWidth ? 50 : 44
            )
            .background {
                Image(bright ? .buttonCrimson : .buttonChrome)
                    .resizable()
                    .accessibilityHidden(true)
                    .overlay {
                        Color.black.opacity(pressed ? 0.27 : isEnabled ? 0 : 0.38)
                    }
                    .clipShape(outline)
            }
            .overlay {
                outline.strokeBorder(
                    LinearGradient(
                        colors: bright
                            ? [Color(hex: 0xFF788C), Theme.accentRed.opacity(0.70), Color(hex: 0x521426)]
                            : [Theme.silver.opacity(isEnabled ? 0.47 : 0.20), Color(hex: 0x403540)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
            .contentShape(outline)
            .scaleEffect(pressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: pressed)
    }
}

extension ButtonStyle where Self == ArenaButtonStyle {
    static var arenaPrimary: ArenaButtonStyle { ArenaButtonStyle(.crimson) }
    static var arenaSecondary: ArenaButtonStyle { ArenaButtonStyle(.chrome) }
}

struct ArenaTabBar: View {
    @Binding var selection: ArenaSection

    var body: some View {
        HStack(spacing: 4) {
            ForEach(ArenaSection.allCases, id: \.self) { section in
                Button {
                    selection = section
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: section.icon)
                            .font(.body.weight(.semibold))
                            .accessibilityHidden(true)
                        Text(section.title)
                            .font(.caption2.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(minHeight: 42)
                }
                .buttonStyle(ArenaButtonStyle(selection == section ? .crimson : .chrome, layout: .tile))
                .accessibilityLabel(section.title)
                .accessibilityAddTraits(selection == section ? .isSelected : [])
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background {
            Theme.bgColor
                .overlay(alignment: .top) {
                    Rectangle().fill(Theme.silver.opacity(0.18)).frame(height: 1)
                }
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

struct StarBalanceLabel: View {
    let stars: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "star.fill")
            Text(ArenaFormat.number(stars))
        }
        .font(.headline.monospacedDigit())
        .foregroundStyle(Theme.gold)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stars) stars")
    }
}

struct ClubArtwork: View {
    let resource: ImageResource
    let ratio: CGFloat

    var body: some View {
        Color.clear
            .aspectRatio(ratio, contentMode: .fit)
            .overlay {
                GeometryReader { geometry in
                    Image(resource)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                }
            }
            .accessibilityHidden(true)
    }
}
