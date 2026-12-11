//
//  ContentView.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @StateObject private var tabBar = TabBarVisibility()

    var body: some View {
        ArenaHost()
            .environmentObject(tabBar)
            .modelContainer(ArenaStore.container)
            .preferredColorScheme(.dark)
    }
}

private struct ArenaHost: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var tabBar: TabBarVisibility
    @AppStorage("arena.onboarding.complete") private var ready = false
    @State private var section: ArenaSection = .club

    var body: some View {
        Group {
            if ready {
                TabView(selection: $section) {
                    NavigationStack {
                        HomeView()
                    }
                    .tag(ArenaSection.club)


                    NavigationStack {
                        SquadView()
                    }
                    .tag(ArenaSection.squad)


                    NavigationStack {
                        TrainingView()
                    }
                    .tag(ArenaSection.train)


                    NavigationStack {
                        ShopView()
                    }
                    .tag(ArenaSection.shop)


                    NavigationStack {
                        TrophyRoomView()
                    }
                    .tag(ArenaSection.trophies)

                }
                .tint(Theme.accentRed)
                .toolbar(.hidden, for: .tabBar)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !tabBar.isHidden {
                        ArenaTabBar(selection: $section)
                    }
                }
                .environment(\.arenaSection, $section)
                .transparentScreenChrome()
            } else {
                OnboardingView { ready = true }
            }
        }
        .task {
            ArenaBootstrap.prepare(context: context)
        }
    }
}

#Preview {
    ContentView()
}
