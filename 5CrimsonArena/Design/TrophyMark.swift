//
//  TrophyMark.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI

struct TrophyMark: View {
    var crowned: Bool

    private let metal = LinearGradient(
        stops: [
            .init(color: Color(hex: 0x5D333E), location: 0),
            .init(color: Color(hex: 0x9DA1AE), location: 0.18),
            .init(color: Color(hex: 0xF5F4F5), location: 0.35),
            .init(color: Color(hex: 0x737280), location: 0.58),
            .init(color: Color(hex: 0xC5C4CD), location: 0.78),
            .init(color: Color(hex: 0x743B4D), location: 1)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    var body: some View {
        VStack(spacing: 0) {
            if crowned {
                CrownMark()
                    .frame(width: 92, height: 32)
                    .rotationEffect(.degrees(-8))
                    .padding(.bottom, 4)
            }

            ZStack {
                Circle()
                    .stroke(metal, lineWidth: 7)
                    .frame(width: 32, height: 32)
                    .offset(x: -48, y: 4)
                Circle()
                    .stroke(metal, lineWidth: 7)
                    .frame(width: 32, height: 32)
                    .offset(x: 48, y: 4)
                CupBowl()
                    .fill(metal)
                    .frame(width: 96, height: 62)
            }
            .frame(height: 72)

            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(metal)
                .frame(width: 12, height: 26)
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(metal)
                .frame(width: 44, height: 8)
                .padding(.top, 3)
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(metal)
                .frame(width: 76, height: 10)
                .padding(.top, 3)
        }
        .frame(width: 160, height: crowned ? 176 : 140)
        .accessibilityLabel(crowned ? "Golden Crown" : "Silver Cup")
    }
}

private struct CupBowl: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width
        let height = rect.height
        path.move(to: CGPoint(x: 0, y: height * 0.08))
        path.addLine(to: CGPoint(x: width, y: height * 0.08))
        path.addQuadCurve(
            to: CGPoint(x: width * 0.64, y: height),
            control: CGPoint(x: width * 0.98, y: height * 0.92)
        )
        path.addLine(to: CGPoint(x: width * 0.36, y: height))
        path.addQuadCurve(
            to: CGPoint(x: 0, y: height * 0.08),
            control: CGPoint(x: width * 0.02, y: height * 0.92)
        )
        path.closeSubpath()
        return path
    }
}

private struct CrownMark: View {
    var body: some View {
        CrownSilhouette()
            .fill(
                LinearGradient(
                    colors: [Color(hex: 0xFFE5A2), Theme.gold, Color(hex: 0xA56617)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(alignment: .bottom) {
                Capsule()
                    .fill(Color(hex: 0x78152A))
                    .frame(width: 44, height: 2)
                    .padding(.bottom, 5)
            }
    }
}

private struct CrownSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        let corners: [(CGFloat, CGFloat)] = [
            (0.04, 0.24), (0.28, 0.54), (0.50, 0.02), (0.72, 0.54),
            (0.96, 0.24), (0.83, 0.96), (0.17, 0.96)
        ]
        var path = Path()
        for (index, point) in corners.enumerated() {
            let vertex = CGPoint(x: rect.minX + point.0 * rect.width, y: rect.minY + point.1 * rect.height)
            if index == 0 { path.move(to: vertex) } else { path.addLine(to: vertex) }
        }
        path.closeSubpath()
        return path
    }
}
