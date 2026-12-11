//
//  GameHUDView.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI

struct GameHUDView<Center: View>: View {
    var onClose: () -> Void
    @ViewBuilder var center: () -> Center

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.silver)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(ArenaButtonStyle(.chrome, layout: .compact))
            .accessibilityLabel("Close")

            Spacer(minLength: 0)
            center()
            Spacer(minLength: 0)
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 20)
    }
}
