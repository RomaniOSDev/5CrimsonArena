import SwiftUI

struct OnboardingView: View {
    var completionTitle = "Enter Club"
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var titleFocused: Bool
    @State private var page = 0

    private let pages: [Page] = [
        Page(
            art: .clubSquadArt,
            title: "BUILD YOUR FIVE",
            message: "Sign player cards, choose your starters, and train the squad. Collect Stars and drills when you return."
        ),
        Page(
            art: .clubKickoffArt,
            title: "TAKE THE SHOT",
            message: "Watch for a shooting window and pick a lane the keeper is leaving open."
        ),
        Page(
            art: .clubCupArt,
            title: "CLAIM THE CROWN",
            message: "Win three Club Cup matches in a row to earn the Golden Crown."
        )
    ]

    var body: some View {
        VStack(spacing: 12) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ClubArtwork(resource: pages[page].art, ratio: 1.25)
                        .clipShape(.rect(cornerRadius: 16))
                    Text(pages[page].title)
                        .font(Theme.display(46, relativeTo: .largeTitle))
                        .foregroundStyle(Theme.silver)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($titleFocused)
                    Text(pages[page].message)
                        .font(.body)
                        .foregroundStyle(Theme.muted)
                }
                .id(page)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 12)
            }
            .scrollBounceBehavior(.basedOnSize)
            Button(page == pages.count - 1 ? completionTitle : "Continue") {
                if page == pages.count - 1 {
                    onFinish()
                } else {
                    move(to: page + 1)
                }
            }
            .buttonStyle(.arenaPrimary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background { AppBackgroundView() }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                move(to: page - 1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(ArenaButtonStyle(.chrome, layout: .compact))
            .opacity(page == 0 ? 0 : 1)
            .disabled(page == 0)
            .accessibilityHidden(page == 0)
            .accessibilityLabel("Previous page")

            HStack(spacing: 5) {
                ForEach(pages.indices, id: \.self) { step in
                    Capsule()
                        .fill(step <= page ? Theme.accentRed : Theme.silver.opacity(0.23))
                        .frame(height: 4)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Step \(page + 1) of \(pages.count)")

            Button("Skip", action: onFinish)
                .buttonStyle(ArenaButtonStyle(.chrome, layout: .compact))
        }
    }

    private func move(to next: Int) {
        guard pages.indices.contains(next) else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
            page = next
        }
        titleFocused = true
    }
}

private struct Page {
    let art: ImageResource
    let title: String
    let message: String
}
