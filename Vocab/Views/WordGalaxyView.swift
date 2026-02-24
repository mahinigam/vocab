//
//  WordGalaxyView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  "Word Galaxy" — Force-directed bubble layout.
//
//  Only words the user has encountered (reviewed at least once) appear.
//  Clusters grow organically as the user studies more words.
//

import SwiftUI
import SwiftData

// MARK: - Physics Node

private struct BubbleNode: Identifiable {
    let id: UUID
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var radius: CGFloat
    let wordID: UUID
    let text: String
    let mastery: VocabWord.MasteryLevel
    let constellation: Constellation
    let constellationIndex: Int
    let seed: Double
    let masteryColor: Color
    let constColor: Color
}

// MARK: - View

struct WordGalaxyView: View {

    @Query(sort: \VocabWord.text) private var allWords: [VocabWord]

    // Only show words the user has actually studied
    private var encounteredWords: [VocabWord] {
        allWords.filter { $0.lastReviewed != nil }
    }

    // Camera
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    // Physics
    @State private var nodes: [BubbleNode] = []
    @State private var settled = false
    @State private var physicsFrames = 0
    @State private var groupCentroids: [Int: (CGFloat, CGFloat)] = [:]

    // Selection
    @State private var selectedWord: VocabWord? = nil
    @State private var showDetail: Bool = false

    // Canvas
    @State private var canvasSize: CGSize = .zero
    @State private var lastWordCount = 0

    // Constellation anchors — fixed positions for each constellation
    // Arranged in a clean radial layout
    private static let constellationAnchors: [Int: CGPoint] = {
        let constellations = Constellation.allCases
        var anchors: [Int: CGPoint] = [:]
        let count = constellations.count
        let radius: CGFloat = 240 // spread from center
        for (i, _) in constellations.enumerated() {
            let angle = (CGFloat(i) / CGFloat(count)) * 2 * .pi - .pi / 2
            anchors[i] = CGPoint(
                x: cos(angle) * radius,
                y: sin(angle) * radius
            )
        }
        return anchors
    }()

    var body: some View {
        ZStack {
            Color(red: 0.02, green: 0.03, blue: 0.05)
                .ignoresSafeArea()

            if encounteredWords.isEmpty {
                // Empty state
                emptyState
            } else {
                // Galaxy Canvas
                TimelineView(.animation(minimumInterval: settled ? 1.0 / 8.0 : 1.0 / 30.0)) { timeline in
                    Canvas(opaque: true, colorMode: .nonLinear, rendersAsynchronously: true) { context, size in
                        if canvasSize != size {
                            DispatchQueue.main.async { canvasSize = size }
                        }
                        let time = timeline.date.timeIntervalSinceReferenceDate
                        drawGalaxy(context: context, size: size, time: time)
                    }
                    .gesture(combinedGesture)
                    .accessibilityRepresentation {
                        ScrollView {
                            VStack {
                                ForEach(nodes) { node in
                                    Button(node.text) {
                                        if let word = allWords.first(where: { $0.id == node.wordID }) {
                                            HapticManager.shared.playStarTapHaptic()
                                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                                selectedWord = word
                                                showDetail = true
                                            }
                                        }
                                    }
                                    .accessibilityLabel("\(node.text). \(node.mastery.rawValue) level. \(node.constellation.rawValue) constellation.")
                                    .accessibilityHint("Double tap to reveal word details.")
                                }
                            }
                        }
                    }
                }
                .ignoresSafeArea()
            }

            // Overlays
            VStack(spacing: 0) {
                mapHeader
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                Spacer()
                if !encounteredWords.isEmpty {
                    legendBar
                        .padding(.bottom, 8)
                }
            }

            // Detail Card
            if let word = selectedWord, showDetail {
                detailCard(word: word)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { initializeNodes() }
        .onChange(of: encounteredWords.count) {
            if encounteredWords.count != lastWordCount {
                lastWordCount = encounteredWords.count
                initializeNodes()
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundStyle(VocabTheme.nebula.opacity(0.5))

            Text("Your Word Galaxy")
                .font(VocabTheme.serifFont(size: 24))
                .foregroundStyle(VocabTheme.starlight)

            Text("Study words in the Darkroom and watch\nyour vocabulary universe expand here.")
                .font(VocabTheme.bodyFont(size: 14))
                .foregroundStyle(VocabTheme.dust.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineSpacing(4)

            // Show faint constellation names as "undiscovered" regions
            HStack(spacing: 12) {
                ForEach(Constellation.allCases) { c in
                    let color = VocabTheme.constellationColor(for: c)
                    VStack(spacing: 4) {
                        Circle()
                            .stroke(color.opacity(0.2), lineWidth: 1)
                            .frame(width: 28, height: 28)
                            .overlay {
                                Image(systemName: c.icon)
                                    .font(.caption2)
                                    .foregroundStyle(color.opacity(0.3))
                            }
                        Text(c.rawValue)
                            .font(.system(size: 7, weight: .medium, design: .monospaced))
                            .foregroundStyle(color.opacity(0.3))
                    }
                }
            }
            .padding(.top, 8)
        }
        .padding(40)
    }

    // MARK: - Node Init (constellation-based positioning)

    private func initializeNodes() {
        let words = encounteredWords
        guard !words.isEmpty else {
            nodes = []
            return
        }

        let constellations = Constellation.allCases
        nodes = words.map { word in
            let cIdx = constellations.firstIndex(of: word.constellation) ?? 0
            let anchor = Self.constellationAnchors[cIdx] ?? .zero

            // Scatter around the constellation anchor
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let dist = CGFloat.random(in: 15...60)

            let radius: CGFloat = switch word.masteryLevel {
            case .novice:   18
            case .familiar: 24
            case .mastered: 32
            }

            return BubbleNode(
                id: word.id,
                x: anchor.x + cos(angle) * dist,
                y: anchor.y + sin(angle) * dist,
                radius: radius,
                wordID: word.id,
                text: word.text,
                mastery: word.masteryLevel,
                constellation: word.constellation,
                constellationIndex: cIdx,
                seed: Double(abs(word.text.hashValue % 1000)),
                masteryColor: VocabTheme.masteryColor(for: word.masteryLevel),
                constColor: VocabTheme.constellationColor(for: word.constellation)
            )
        }
        settled = false
        physicsFrames = 0
        computeCentroids()
    }

    // MARK: - Centroids

    private func computeCentroids() {
        var groups: [Int: (sumX: CGFloat, sumY: CGFloat, count: Int)] = [:]
        for n in nodes {
            let g = groups[n.constellationIndex, default: (0, 0, 0)]
            groups[n.constellationIndex] = (g.sumX + n.x, g.sumY + n.y, g.count + 1)
        }
        groupCentroids = groups.mapValues { ($0.sumX / CGFloat($0.count), $0.sumY / CGFloat($0.count)) }
    }

    // MARK: - Physics

    private func physicsStep() {
        guard !settled, nodes.count > 0 else { return }

        let damping: CGFloat = 0.86
        var maxV: CGFloat = 0

        let count = nodes.count
        for i in 0..<count {
            // Collision repulsion
            for j in (i + 1)..<count {
                let dx = nodes[j].x - nodes[i].x
                let dy = nodes[j].y - nodes[i].y
                let distSq = dx * dx + dy * dy
                let minDist = nodes[i].radius + nodes[j].radius + 16
                let minDistSq = minDist * minDist

                if distSq < minDistSq {
                    let dist = sqrt(distSq)
                    let force = (minDist - dist) * 0.18
                    let invDist = 1.0 / max(dist, 0.1)
                    let fx = dx * invDist * force
                    let fy = dy * invDist * force
                    nodes[i].vx -= fx
                    nodes[i].vy -= fy
                    nodes[j].vx += fx
                    nodes[j].vy += fy
                }
            }

            // Gentle pull toward constellation anchor (not centroid — anchor is fixed)
            if let anchor = Self.constellationAnchors[nodes[i].constellationIndex] {
                nodes[i].vx += (anchor.x - nodes[i].x) * 0.002
                nodes[i].vy += (anchor.y - nodes[i].y) * 0.002
            }

            // Integrate
            nodes[i].vx *= damping
            nodes[i].vy *= damping
            nodes[i].x += nodes[i].vx
            nodes[i].y += nodes[i].vy

            let v = abs(nodes[i].vx) + abs(nodes[i].vy)
            if v > maxV { maxV = v }
        }

        physicsFrames += 1
        if maxV < 0.03 || physicsFrames > 250 { settled = true }
        if physicsFrames % 15 == 0 { computeCentroids() }
    }

    // MARK: - Drawing

    private func drawGalaxy(context: GraphicsContext, size: CGSize, time: Double) {
        physicsStep()

        // Background fill
        context.fill(
            Rectangle().path(in: CGRect(origin: .zero, size: size)),
            with: .color(Color(red: 0.02, green: 0.03, blue: 0.05))
        )

        let cx = size.width / 2
        let cy = size.height / 2

        // Constellation labels + glows (only for constellations with members)
        let activeConstellations = Set(nodes.map { $0.constellationIndex })
        for cIdx in activeConstellations {
            let constellation = Constellation.allCases[cIdx]
            let color = VocabTheme.constellationColor(for: constellation)

            // Use centroid if available, else anchor
            let center: (CGFloat, CGFloat)
            if let c = groupCentroids[cIdx] {
                center = c
            } else if let a = Self.constellationAnchors[cIdx] {
                center = (a.x, a.y)
            } else { continue }

            let screenX = cx + (center.0 + offset.width) * scale
            let screenY = cy + (center.1 + offset.height) * scale

            // Cluster glow
            let memberCount = nodes.filter { $0.constellationIndex == cIdx }.count
            let glowR = (60 + CGFloat(memberCount) * 12) * scale
            context.fill(
                Circle().path(in: CGRect(x: screenX - glowR, y: screenY - glowR, width: glowR * 2, height: glowR * 2)),
                with: .color(color.opacity(0.03))
            )

            // Label above cluster
            let label = Text(constellation.rawValue)
                .font(.system(size: max(8, 10 * scale), weight: .semibold, design: .monospaced))
                .foregroundColor(color.opacity(0.55))
            context.draw(context.resolve(label), at: CGPoint(x: screenX, y: screenY - glowR * 0.6))
        }

        // Draw bubbles
        for node in nodes {
            let screenX = cx + (node.x + offset.width) * scale
            let screenY = cy + (node.y + offset.height) * scale
            let r = node.radius * scale

            guard screenX + r > -20 && screenX - r < size.width + 20 &&
                  screenY + r > -20 && screenY - r < size.height + 20 else { continue }

            let isSelected = node.wordID == selectedWord?.id

            // Breathing
            let breath = 1.0 + sin(time * 0.8 + node.seed * 0.5) * 0.02
            let drawR = r * breath

            // Mastered glow
            if node.mastery == .mastered {
                let gR = drawR * 1.5
                context.fill(
                    Circle().path(in: CGRect(x: screenX - gR, y: screenY - gR, width: gR * 2, height: gR * 2)),
                    with: .color(node.masteryColor.opacity(0.1))
                )
            }

            // Bubble body
            context.fill(
                Circle().path(in: CGRect(x: screenX - drawR, y: screenY - drawR, width: drawR * 2, height: drawR * 2)),
                with: .color(node.constColor.opacity(0.22))
            )

            // Inner disc
            let innerR = drawR * 0.82
            context.fill(
                Circle().path(in: CGRect(x: screenX - innerR, y: screenY - innerR, width: innerR * 2, height: innerR * 2)),
                with: .color(node.masteryColor.opacity(node.mastery == .mastered ? 0.3 : 0.18))
            )

            // Border
            context.stroke(
                Circle().path(in: CGRect(x: screenX - drawR, y: screenY - drawR, width: drawR * 2, height: drawR * 2)),
                with: .color(node.constColor.opacity(isSelected ? 0.9 : 0.35)),
                lineWidth: isSelected ? 2.5 : 0.8
            )

            // Word label
            if drawR > 10 {
                let fontSize = max(7, min(12, drawR * 0.38))
                let text = Text(node.text.capitalized)
                    .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                    .foregroundColor(VocabTheme.starlight.opacity(0.85))
                context.draw(context.resolve(text), at: CGPoint(x: screenX, y: screenY))
            }

            // Mastery star
            if node.mastery == .mastered && drawR > 16 {
                let icon = Text("✦")
                    .font(.system(size: max(6, drawR * 0.2)))
                    .foregroundColor(VocabTheme.aurora.opacity(0.7))
                context.draw(context.resolve(icon), at: CGPoint(x: screenX, y: screenY - drawR * 0.55))
            }
        }
    }

    // MARK: - Gestures

    private var combinedGesture: some Gesture {
        panGesture.simultaneously(with: zoomGesture).simultaneously(with: tapGesture)
    }

    private var panGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                offset = CGSize(
                    width: lastOffset.width + value.translation.width / scale,
                    height: lastOffset.height + value.translation.height / scale
                )
            }
            .onEnded { _ in lastOffset = offset }
    }

    private var zoomGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                scale = max(0.3, min(8.0, lastScale * value))
            }
            .onEnded { _ in lastScale = scale }
    }

    private var tapGesture: some Gesture {
        SpatialTapGesture()
            .onEnded { value in handleTap(at: value.location) }
    }

    private func handleTap(at location: CGPoint) {
        let cx = canvasSize.width / 2
        let cy = canvasSize.height / 2

        var closest: VocabWord? = nil
        var closestDist: CGFloat = .infinity

        for node in nodes {
            let sx = cx + (node.x + offset.width) * scale
            let sy = cy + (node.y + offset.height) * scale
            let dx = sx - location.x
            let dy = sy - location.y
            let distSq = dx * dx + dy * dy
            let tapR = max(node.radius * scale, 30)

            if distSq < tapR * tapR && distSq < closestDist {
                if let word = allWords.first(where: { $0.id == node.wordID }) {
                    closest = word
                    closestDist = distSq
                }
            }
        }

        if let found = closest {
            HapticManager.shared.playStarTapHaptic()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                selectedWord = found
                showDetail = true
            }
        } else if showDetail {
            withAnimation(.spring(response: 0.3)) {
                showDetail = false
                selectedWord = nil
            }
        }
    }

    // MARK: - UI Overlays

    private var mapHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("THE OBSERVATORY")
                    .font(VocabTheme.monoFont(size: 9))
                    .foregroundStyle(VocabTheme.dust.opacity(0.6))
                    .tracking(3)

                let count = encounteredWords.count
                let masteredCount = encounteredWords.filter { $0.masteryLevel == .mastered }.count
                if count > 0 {
                    Text("\(masteredCount) of \(count) words mastered")
                        .font(VocabTheme.monoFont(size: 10))
                        .foregroundStyle(VocabTheme.dust.opacity(0.5))
                }
            }
            Spacer()
            HStack(spacing: 8) {
                // Zoom out
                Button {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        scale = max(0.3, scale * 0.7)
                        lastScale = scale
                    }
                } label: {
                    Image(systemName: "minus.magnifyingglass")
                        .font(.caption)
                        .foregroundStyle(VocabTheme.dust)
                        .padding(8)
                        .background(Circle().fill(VocabTheme.starlight.opacity(0.08)))
                        .glassEffect(.regular, in: .circle)
                }

                // Zoom in
                Button {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        scale = min(8.0, scale * 1.5)
                        lastScale = scale
                    }
                } label: {
                    Image(systemName: "plus.magnifyingglass")
                        .font(.caption)
                        .foregroundStyle(VocabTheme.dust)
                        .padding(8)
                        .background(Circle().fill(VocabTheme.starlight.opacity(0.08)))
                        .glassEffect(.regular, in: .circle)
                }

                // Reset
                if scale != 1.0 || offset != .zero {
                    Button {
                        withAnimation(.spring(response: 1.0, dampingFraction: 0.8)) {
                            scale = 1.0
                            lastScale = 1.0
                            offset = .zero
                            lastOffset = .zero
                        }
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.caption)
                            .foregroundStyle(VocabTheme.dust)
                            .padding(8)
                            .background(Circle().fill(VocabTheme.starlight.opacity(0.08)))
                            .glassEffect(.regular, in: .circle)
                    }
                }
            }
        }
    }

    private var legendBar: some View {
        HStack(spacing: 14) {
            legendDot(color: VocabTheme.aurora, label: "Mastered")
            legendDot(color: VocabTheme.ember, label: "Familiar")
            legendDot(color: VocabTheme.dust, label: "Novice")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: .capsule)
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label)
                .font(VocabTheme.monoFont(size: 9))
                .foregroundStyle(VocabTheme.dust)
        }
    }

    private func detailCard(word: VocabWord) -> some View {
        VStack(spacing: 0) {
            Spacer()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: word.constellation.icon).font(.caption2)
                        Text(word.constellation.rawValue).font(VocabTheme.monoFont(size: 10))
                    }
                    .foregroundStyle(VocabTheme.constellationColor(for: word.constellation))

                    Spacer()

                    HStack(spacing: 5) {
                        Image(systemName: word.masteryLevel.icon).font(.caption2)
                        Text(word.masteryLevel.rawValue).font(VocabTheme.monoFont(size: 10))
                    }
                    .foregroundStyle(VocabTheme.masteryColor(for: word.masteryLevel))

                    Spacer()

                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            showDetail = false
                            selectedWord = nil
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(VocabTheme.dust.opacity(0.6))
                    }
                }

                Text(word.text)
                    .font(VocabTheme.serifFont(size: 28))
                    .foregroundStyle(VocabTheme.starlight)
                Text(word.definition)
                    .font(VocabTheme.bodyFont(size: 15))
                    .foregroundStyle(VocabTheme.starlight.opacity(0.85))
                    .lineSpacing(4)

                if !word.etymology.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "scroll").font(.caption2)
                        Text(word.etymology).font(VocabTheme.monoFont(size: 10))
                    }
                    .foregroundStyle(VocabTheme.corona.opacity(0.7))
                }

                Button {
                    PronunciationManager.shared.pronounce(word.text)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "speaker.wave.2.fill").font(.caption)
                        Text("Pronounce").font(VocabTheme.monoFont(size: 11))
                    }
                    .foregroundStyle(VocabTheme.nebula)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(VocabTheme.nebula.opacity(0.12)))
                    .glassEffect(.regular, in: .capsule)
                }
                .padding(.top, 4)
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.5), radius: 30, y: -10)
            )
            .glassEffect(.regular, in: .rect(cornerRadius: 24))
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
        .onTapGesture { }
    }
}
