//
//  AppBackgroundView.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI

struct AppBackgroundView: View {
    var body: some View {
        ZStack {
            Theme.bgColor
            RadialGradient(
                colors: [Theme.accentRed.opacity(0.29), .clear],
                center: .topTrailing,
                startRadius: 12,
                endRadius: 320
            )
            RadialGradient(
                colors: [Theme.accentRed.opacity(0.15), .clear],
                center: .bottomLeading,
                startRadius: 8,
                endRadius: 260
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
