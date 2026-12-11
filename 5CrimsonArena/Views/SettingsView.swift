import StoreKit
import SwiftUI
import UIKit

enum SettingsLinks: String {
    case privacy = "https://www.termsfeed.com/live/9537f7a1-2a6e-46ce-a0c2-93937fc27a6f"
    case terms = "https://www.termsfeed.com/live/fcb0d3a0-0724-45f8-958d-cbc50324ce33"
}

struct SettingsView: View {
    @State private var showingOnboarding = false
    @State private var linkUnavailable = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                section("App") {
                    settingsButton("Rate Us", icon: "star") { rateApp() }
                    settingsButton("Replay Tutorial", icon: "play.rectangle") {
                        showingOnboarding = true
                    }
                }
                section("Legal") {
                    settingsButton("Privacy", icon: "hand.raised", external: true) { open(.privacy) }
                    settingsButton("Terms", icon: "doc.text", external: true) { open(.terms) }
                }
            }
            .padding(20)
        }
        .background { AppBackgroundView() }
        .navigationTitle("Settings")
        .toolbar(.hidden, for: .tabBar)
        .fullScreenCover(isPresented: $showingOnboarding) {
            OnboardingView(completionTitle: "Done") { showingOnboarding = false }
        }
        .alert("Could not open link", isPresented: $linkUnavailable) {
            Button("OK", role: .cancel) {}
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(Theme.display(25, relativeTo: .title2))
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func settingsButton(
        _ title: String, icon: String, external: Bool = false, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: icon)
                Spacer(minLength: 8)
                Image(systemName: external ? "arrow.up.right" : "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.muted)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 4)
        }
        .buttonStyle(.arenaSecondary)
    }

    private func open(_ link: SettingsLinks) {
        guard let url = URL(string: link.rawValue) else {
            linkUnavailable = true
            return
        }
        UIApplication.shared.open(url) { opened in
            if !opened { linkUnavailable = true }
        }
    }

    private func rateApp() {
        if let windowScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) {
            SKStoreReviewController.requestReview(in: windowScene)
        }
    }
}
