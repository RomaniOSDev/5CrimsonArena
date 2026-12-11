//
//  MatchPitchView.swift
//  5CrimsonArena
//
//  Created by Roman on 12/9/26.
//

import SwiftUI

struct MatchPitchView: View {
    var critical: Bool
    var blockedLane: ShotLane
    var goal: MatchGoal?
    var lineup: MatchLineup
    var frozen: Bool
    var reduceMotion: Bool

    var body: some View {
        Group {
            if frozen {
                pitch(at: .now, animated: false)
            } else if reduceMotion {
                TimelineView(.periodic(from: .now, by: 0.18)) { timeline in
                    pitch(at: timeline.date, animated: false)
                }
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                    pitch(at: timeline.date, animated: true)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func pitch(at date: Date, animated: Bool) -> some View {
        Canvas { context, size in
            guard size.width > 68, size.height > 74 else { return }
            let field = CGRect(x: 21, y: 23, width: size.width - 42, height: size.height - 46)
            let age = goal.map { max(0, date.timeIntervalSince($0.startedAt)) } ?? .infinity
            let activeGoal = !frozen && age < MatchGoal.duration ? goal : nil
            let impact = activeGoal != nil && (!animated || age >= MatchGoal.flightDuration)
            let netMotion = impact && animated
                ? sin((age - MatchGoal.flightDuration) * 25) * max(0, 1 - (age - MatchGoal.flightDuration) * 2.2)
                : 0

            drawStadium(size: size, field: field, context: &context)
            drawTurf(in: field, context: &context)
            drawMarkings(in: field, context: &context)
            for top in [true, false] {
                let scoredHere = impact && activeGoal?.homeScored == top
                drawGoal(top: top, field: field, hot: scoredHere, flex: scoredHere ? netMotion : 0, context: &context)
            }

            let ball: CGPoint
            if let activeGoal {
                ball = shotPoint(for: activeGoal, age: age, animated: animated, field: field)
                if !impact {
                    for step in (1...5).reversed() {
                        let trail = shotPoint(for: activeGoal, age: max(0, age - Double(step) * 0.017), animated: true, field: field)
                        let radius = 5 - CGFloat(step) * 0.55
                        let dot = CGRect(x: trail.x - radius, y: trail.y - radius, width: radius * 2, height: radius * 2)
                        context.fill(Path(ellipseIn: dot), with: .color(Theme.gold.opacity(0.64 - Double(step) * 0.09)))
                    }
                }
            } else {
                ball = ballPoint(at: date, animated: animated, field: field)
            }

            if critical && activeGoal == nil {
                drawTargets(from: ball, field: field, context: &context)
            }
            drawPlayers(ball: ball, at: date, animated: animated, goal: activeGoal, age: age, field: field, context: &context)
            drawBall(ball, context: &context)

            if impact, let activeGoal {
                drawCelebration(activeGoal, age: age, animated: animated, field: field, context: &context)
            }
        }
    }

    private func drawStadium(size: CGSize, field: CGRect, context: inout GraphicsContext) {
        let bounds = CGRect(origin: .zero, size: size)
        context.fill(Path(roundedRect: bounds, cornerRadius: 14), with: .color(Color(hex: 0x1B141C)))
        context.stroke(Path(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 14),
                       with: .color(Theme.silver.opacity(0.15)), lineWidth: 1)

        for side in [field.minX, field.maxX] {
            let left = side == field.minX
            let x = left ? side - 15 : side + 5
            let rows = max(1, Int(field.height / 10))
            for row in 0..<rows {
                for seat in 0..<2 {
                    let shade: Color = (row + seat * 3).isMultiple(of: 7) ? Theme.accentRed : Theme.silver
                    let rect = CGRect(x: x + CGFloat(seat) * 5, y: field.minY + CGFloat(row) * 10 + 2,
                                      width: 3, height: 4)
                    context.fill(Path(rect), with: .color(shade.opacity(shade == Theme.accentRed ? 0.74 : 0.26)))
                }
            }

            let rail = CGRect(x: left ? side - 5 : side + 3, y: field.minY, width: 2, height: field.height)
            context.fill(Path(rail), with: .color(Theme.accentRed.opacity(0.58)))
        }
    }

    private func drawTargets(from ball: CGPoint, field: CGRect, context: inout GraphicsContext) {
        for lane in ShotLane.allCases {
            let target = locate(lane.x, 0.028, in: field)
            let covered = lane == blockedLane
            let shade = covered ? Theme.accentRed : Theme.gold
            if !covered {
                var guide = Path()
                guide.move(to: ball)
                guide.addLine(to: target)
                context.stroke(guide, with: .color(shade.opacity(0.48)), style: StrokeStyle(lineWidth: 1.5, dash: [3, 5]))
            }
            context.draw(Text(Image(systemName: covered ? "xmark.circle.fill" : "scope"))
                .font(.system(size: 14, weight: .bold)).foregroundStyle(shade), at: target)
        }
    }

    private func drawTurf(in field: CGRect, context: inout GraphicsContext) {
        let dark = Color(hex: 0x112F28)
        let light = Color(hex: 0x184137)
        context.fill(Path(roundedRect: field, cornerRadius: 10), with: .color(dark))
        let bands = 8
        let bandHeight = field.height / CGFloat(bands)
        for index in 0..<bands where index.isMultiple(of: 2) {
            let band = CGRect(x: field.minX, y: field.minY + CGFloat(index) * bandHeight, width: field.width, height: bandHeight)
            context.fill(Path(band), with: .color(light))
        }
        if critical {
            let box = penaltyBox(in: field, top: true)
            context.fill(Path(box), with: .color(Theme.accentRed.opacity(0.22)))
        }
    }

    private func drawMarkings(in field: CGRect, context: inout GraphicsContext) {
        let line = GraphicsContext.Shading.color(Theme.silver.opacity(0.82))
        let style = StrokeStyle(lineWidth: 1.4)
        context.stroke(Path(roundedRect: field.insetBy(dx: 1, dy: 1), cornerRadius: 8), with: line, style: style)

        var marks = Path()
        marks.move(to: CGPoint(x: field.minX, y: field.midY))
        marks.addLine(to: CGPoint(x: field.maxX, y: field.midY))
        context.stroke(marks, with: line, style: style)

        let circle = CGRect(x: field.midX - 36, y: field.midY - 36, width: 72, height: 72)
        context.stroke(Path(ellipseIn: circle), with: line, style: style)
        context.fill(Path(ellipseIn: CGRect(x: field.midX - 3, y: field.midY - 3, width: 6, height: 6)), with: line)

        for top in [true, false] {
            context.stroke(Path(penaltyBox(in: field, top: top)), with: line, style: style)
            context.stroke(Path(sixYardBox(in: field, top: top)), with: line, style: style)
            let spotY = top ? field.minY + field.height * 0.16 : field.maxY - field.height * 0.16
            context.fill(
                Path(ellipseIn: CGRect(x: field.midX - 3, y: spotY - 3, width: 6, height: 6)),
                with: line
            )
        }
    }

    private func penaltyBox(in field: CGRect, top: Bool) -> CGRect {
        let height = field.height * 0.18
        let width = field.width * 0.62
        let y = top ? field.minY : field.maxY - height
        return CGRect(x: field.midX - width / 2, y: y, width: width, height: height)
    }

    private func sixYardBox(in field: CGRect, top: Bool) -> CGRect {
        let height = field.height * 0.08
        let width = field.width * 0.36
        let y = top ? field.minY : field.maxY - height
        return CGRect(x: field.midX - width / 2, y: y, width: width, height: height)
    }

    private func drawGoal(top: Bool, field: CGRect, hot: Bool, flex: Double, context: inout GraphicsContext) {
        let width = field.width * 0.30
        let depth: CGFloat = 16
        let x = field.midX - width / 2
        let y = top ? field.minY - depth : field.maxY
        let goal = CGRect(x: x, y: y, width: width, height: depth)
        context.fill(Path(goal), with: .color(hot ? Theme.gold.opacity(0.40) : Theme.silver.opacity(0.16)))

        var net = Path()
        for step in 1...7 {
            let lineX = x + width * CGFloat(step) / 8
            let bend = CGFloat(flex) * sin(CGFloat(step) * .pi / 8) * 5
            net.move(to: CGPoint(x: lineX, y: y))
            net.addQuadCurve(to: CGPoint(x: lineX, y: y + depth),
                             control: CGPoint(x: lineX + bend, y: y + depth / 2))
        }
        for row in 1...2 {
            let lineY = y + depth * CGFloat(row) / 3
            net.move(to: CGPoint(x: x, y: lineY))
            net.addQuadCurve(to: CGPoint(x: x + width, y: lineY),
                             control: CGPoint(x: x + width / 2, y: lineY + CGFloat(flex) * 9))
        }
        context.stroke(net, with: .color(hot ? Theme.gold : Theme.silver.opacity(0.55)), lineWidth: 1)

        var posts = Path()
        posts.move(to: CGPoint(x: x, y: top ? y + depth : y))
        posts.addLine(to: CGPoint(x: x, y: top ? y : y + depth))
        posts.move(to: CGPoint(x: x + width, y: top ? y + depth : y))
        posts.addLine(to: CGPoint(x: x + width, y: top ? y : y + depth))
        posts.move(to: CGPoint(x: x, y: top ? y : y + depth))
        posts.addLine(to: CGPoint(x: x + width, y: top ? y : y + depth))
        context.stroke(posts, with: .color(Theme.silver), style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }

    private func ballPoint(at date: Date, animated: Bool, field: CGRect) -> CGPoint {
        if critical { return locate(0.50, 0.23, in: field) }
        return openPlayBall(at: date, animated: animated, field: field)
    }

    private func openPlayBall(at date: Date, animated: Bool, field: CGRect) -> CGPoint {
        let waypoints: [(CGFloat, CGFloat)] = [
            (0.50, 0.82), (0.30, 0.70), (0.58, 0.58), (0.42, 0.46),
            (0.66, 0.34), (0.48, 0.24), (0.34, 0.36), (0.52, 0.50), (0.70, 0.64)
        ]
        let step = animated ? date.timeIntervalSinceReferenceDate / 0.85 : 0
        let index = Int(step) % waypoints.count
        let next = (index + 1) % waypoints.count
        let raw = step - floor(step)
        let eased = raw * raw * (3 - 2 * raw)
        let from = waypoints[index]
        let to = waypoints[next]
        let x = from.0 + (to.0 - from.0) * eased
        let y = from.1 + (to.1 - from.1) * eased
        return locate(x, y, in: field)
    }

    private func shotPoint(for goal: MatchGoal, age: Double, animated: Bool, field: CGRect) -> CGPoint {
        let origin = goal.setPiece
            ? locate(0.50, 0.23, in: field)
            : openPlayBall(at: goal.startedAt, animated: animated, field: field)
        let target = CGPoint(x: field.minX + field.width * goal.lane.x,
                             y: goal.homeScored ? field.minY - 7 : field.maxY + 7)
        let progress = animated ? min(1, age / MatchGoal.flightDuration) : 1
        let eased = CGFloat(1 - pow(1 - progress, 1.55))
        let arc = sin(eased * .pi) * (goal.lane == .left ? -12 : 12)
        return CGPoint(x: origin.x + (target.x - origin.x) * eased + arc,
                       y: origin.y + (target.y - origin.y) * eased)
    }

    private func drawPlayers(ball: CGPoint, at date: Date, animated: Bool, goal: MatchGoal?,
                             age: Double, field: CGRect, context: inout GraphicsContext) {
        let home: [(Int, CGFloat, CGFloat)] = [
            (1, 0.50, 0.92), (2, 0.21, 0.73), (4, 0.77, 0.76), (8, 0.65, 0.58), (9, 0.39, 0.41)
        ]
        let away: [(Int, CGFloat, CGFloat)] = [
            (1, 0.50, 0.08), (2, 0.19, 0.31), (4, 0.80, 0.24), (8, 0.60, 0.38), (9, 0.30, 0.55)
        ]
        for isHome in [false, true] {
            for player in isHome ? home : away {
                let number = player.0
                let keeper = number == 1
                let shooting = critical || (goal?.setPiece == true && age < 0.5)
                let time = animated ? date.timeIntervalSinceReferenceDate : 0
                let phase = time * 3 + Double(number)
                var anchor = locate(player.1 + sin(phase) * 0.055, player.2 + cos(phase * 0.76) * 0.035, in: field)
                var dive: Double = 0
                if keeper {
                    let defendingGoal = goal.flatMap { $0.homeScored != isHome ? $0 : nil }
                    let lane = defendingGoal?.keeperLane ?? (shooting && !isHome ? blockedLane : .center)
                    anchor = locate(lane.x, isHome ? 0.93 : 0.07, in: field)
                    if let defendingGoal, animated {
                        let progress = min(age / MatchGoal.flightDuration, 1)
                        let direction: Double = defendingGoal.lane == .left ? -1 : 1
                        dive = direction * progress
                        anchor.x += CGFloat(dive) * 13
                    }
                } else if shooting && isHome && number == 9 {
                    anchor = locate(0.50, 0.27, in: field)
                } else {
                    let distance = hypot(ball.x - anchor.x, ball.y - anchor.y)
                    let follow = max(0.04, 0.34 - distance / 960)
                    anchor.x += (ball.x - anchor.x) * follow
                    anchor.y += (ball.y - anchor.y) * follow
                }

                let signed = LineupSlot(rawValue: number).map { lineup.ratings[$0] != nil } ?? false
                let kit = isHome ? (signed ? Theme.accentRed : Color(hex: 0xA6334E)) : Theme.silver
                let gait = animated && !keeper ? sin(time * 17 + Double(number)) : 0
                drawSprite(at: anchor, number: number, kit: kit, home: isHome, signed: signed,
                           gait: gait, dive: dive, context: &context)
            }
        }
    }

    private func drawSprite(at point: CGPoint, number: Int, kit: Color, home: Bool, signed: Bool,
                            gait: Double, dive: Double, context: inout GraphicsContext) {
        let x = point.x.rounded()
        let y = point.y.rounded()
        let shadow = CGRect(x: x - 11, y: y + 8, width: 22, height: 6)
        context.fill(Path(ellipseIn: shadow), with: .color(.black.opacity(0.41)))
        if signed && home {
            context.stroke(Path(ellipseIn: shadow.insetBy(dx: -2, dy: -2)), with: .color(kit.opacity(0.72)), lineWidth: 1)
        }

        var sprite = context
        sprite.translateBy(x: x, y: y)
        sprite.rotate(by: .degrees(dive * 65))
        let skin = [Color(hex: 0xF2C18F), Color(hex: 0xB77D5D), Color(hex: 0x89573F)][number % 3]
        let stride = (gait * 3).rounded()
        let pieces: [(CGRect, Color)] = [
            (CGRect(x: -6, y: 3, width: 5, height: 8 + stride), Color(hex: 0x181621)),
            (CGRect(x: 1, y: 3, width: 5, height: 8 - stride), Color(hex: 0x181621)),
            (CGRect(x: -7, y: 9 + stride, width: 6, height: 3), Theme.silver),
            (CGRect(x: 1, y: 9 - stride, width: 6, height: 3), Theme.silver),
            (CGRect(x: -10, y: -5, width: 4, height: 8), skin),
            (CGRect(x: 6, y: -5, width: 4, height: 8), skin),
            (CGRect(x: -10, y: -6, width: 20, height: 5), kit),
            (CGRect(x: -7, y: -6, width: 14, height: 12), kit),
            (CGRect(x: -5, y: -16, width: 10, height: 10), skin),
            (CGRect(x: -5, y: -17, width: 10, height: 4), Color(hex: 0x282027))
        ]
        for (rect, color) in pieces {
            sprite.fill(Path(rect), with: .color(color))
        }
        sprite.draw(Text("\(number)").font(.system(size: 8, weight: .black, design: .monospaced))
            .foregroundStyle(home ? .white : Theme.bgColor), at: CGPoint(x: 0, y: 0))
    }

    private func drawBall(_ center: CGPoint, context: inout GraphicsContext) {
        let ball = CGRect(x: center.x - 5, y: center.y - 5, width: 10, height: 10)
        context.fill(Path(ellipseIn: ball.offsetBy(dx: 1, dy: 3)), with: .color(.black.opacity(0.46)))
        context.fill(Path(ellipseIn: ball), with: .color(.white))
        context.stroke(Path(ellipseIn: ball), with: .color(Theme.bgColor), lineWidth: 1)
        context.fill(Path(ellipseIn: ball.insetBy(dx: 3, dy: 3)), with: .color(Theme.bgColor))
    }

    private func drawCelebration(_ goal: MatchGoal, age: Double, animated: Bool,
                                 field: CGRect, context: inout GraphicsContext) {
        let impact = max(0, age - MatchGoal.flightDuration)
        let tint = goal.homeScored ? Theme.gold : Theme.silver
        if animated {
            let burst = min(1, impact / 0.72)
            let origin = locate(goal.lane.x, goal.homeScored ? 0.025 : 0.975, in: field)
            for index in 0..<18 {
                let angle = Double(index) / 18 * Double.pi * 2
                let distance = (12 + burst * 66) * (index.isMultiple(of: 2) ? 1 : 0.66)
                let dot = CGPoint(x: origin.x + cos(angle) * distance,
                                  y: origin.y + abs(sin(angle)) * distance * (goal.homeScored ? 1 : -1))
                let spark = CGRect(x: dot.x - 2, y: dot.y - 2, width: 4, height: 4)
                context.fill(Path(spark), with: .color(tint.opacity(1 - burst)))
            }
        }

        let entrance = animated ? min(1, impact / 0.18) : 1
        let offset = CGFloat((1 - entrance) * 18)
        let width = min(field.width - 24, 210)
        let badge = CGRect(x: field.midX - width / 2, y: field.midY - 34 + offset, width: width, height: 68)
        let outline = Path(roundedRect: badge, cornerRadius: 12)
        context.fill(outline, with: .color(goal.homeScored ? Color(hex: 0x78112C) : Color(hex: 0x261D2B)))
        context.stroke(outline, with: .color(tint), lineWidth: 1.5)
        context.draw(Text(goal.homeScored ? "GOAL!" : "RIVAL GOAL")
            .font(Theme.display(goal.homeScored ? 43 : 31))
            .foregroundStyle(.white), at: CGPoint(x: badge.midX, y: badge.midY))
    }

    private func locate(_ x: CGFloat, _ y: CGFloat, in field: CGRect) -> CGPoint {
        CGPoint(x: field.minX + field.width * x, y: field.minY + field.height * y)
    }
}
