//
//  StarfieldBackground.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Animated deep-space background that gives every screen depth and atmosphere.
//

import SwiftUI

/// A subtle animated starfield drawn behind all content.
struct StarfieldBackground: View {

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate

                // Deep void base
                context.fill(
                    Rectangle().path(in: CGRect(origin: .zero, size: size)),
                    with: .color(VocabTheme.void)
                )

                // Subtle radial nebula glow at center
                let nebulaCenter = CGPoint(x: size.width * 0.45, y: size.height * 0.3)
                let nebulaSize: CGFloat = max(size.width, size.height) * 0.8
                context.fill(
                    Circle().path(in: CGRect(
                        x: nebulaCenter.x - nebulaSize / 2,
                        y: nebulaCenter.y - nebulaSize / 2,
                        width: nebulaSize,
                        height: nebulaSize
                    )),
                    with: .color(VocabTheme.nebula.opacity(0.025))
                )

                // Ambient stars (3 layers with parallax-like shimmer)
                for i in 0..<100 {
                    let seed = Double(i)
                    let layer = i % 3       // 0=near bright, 1=mid, 2=far dim
                    let speed = [0.06, 0.03, 0.015][layer]
                    let baseSize: CGFloat = [2.2, 1.6, 1.0][layer]
                    let baseAlpha = [0.6, 0.35, 0.15][layer]

                    let x = fmod(seed * 137.508 + time * speed * 3.0, 1.0) * size.width
                    let y = fmod(seed * 89.233 + sin(time * 0.05 + seed) * 0.01, 1.0) * size.height

                    let twinkle = 0.5 + 0.5 * sin(time * (1.0 + seed * 0.1) + seed * 3.7)
                    let alpha = baseAlpha * twinkle

                    // Warm or cool star colour based on index
                    let color: Color = (i % 5 == 0) ? VocabTheme.corona : ((i % 3 == 0) ? VocabTheme.nebula : VocabTheme.starlight)

                    context.fill(
                        Circle().path(in: CGRect(x: x, y: y, width: baseSize, height: baseSize)),
                        with: .color(color.opacity(alpha))
                    )
                }
            }
        }
        .ignoresSafeArea()
    }
}
