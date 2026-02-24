//
//  ConstellationMapView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Interactive star-map — Canvas + TimelineView at 60 fps.
//
//  Features:
//   1. Breathing stars (sine-wave pulse, out-of-phase)
//   2. Mastery = brightness (novice dim → mastered full corona)
//   3. Tap burst animation + glass detail card (slide-up sheet)
//   4. Flowing constellation lines (traveling light dots)
//   5. Auto-tour mode (camera flies between constellations)
//   6. Constellation label tap → zoom to cluster
//   7. Shooting star particles
//

import SwiftUI
import SwiftData

//
//  ConstellationMapView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Interactive star-map — Canvas + TimelineView at 60 fps.
//
//  Features:
//   1. Breathing stars (subtle sine-wave pulse)
//   2. Mastery = color (dust/ember/aurora) + brightness
//   3. Tap burst animation + glass detail card (slide-up sheet)
//   4. Auto-tour mode (camera flies between constellations)
//   5. Constellation label tap → zoom to cluster
//   6. Interactive Mesh: Pan, Zoom, and Rotation
//

import SwiftUI
import SwiftData

struct ConstellationMapView: View {

    @Query(sort: \VocabWord.text) private var allWords: [VocabWord]

    // MARK: - Camera State

    @State private var scale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var rotation: Angle = .zero
    
    @State private var lastScale: CGFloat = 1.0
    @State private var lastOffset: CGSize = .zero
    @State private var lastRotation: Angle = .zero

    // Camera animation targets (for tour & label-tap)
    @State private var isAnimatingCamera: Bool = false

    // MARK: - Selection & Detail

    @State private var selectedWord: VocabWord? = nil
    @State private var showDetail: Bool = false

    // MARK: - Tap Burst

    @State private var burstLocation: CGPoint? = nil
    @State private var burstTime: Date = .distantPast

    // MARK: - Auto Tour

    @State private var isTourActive: Bool = false
    @State private var tourIndex: Int = 0
    @State private var tourTimer: Timer? = nil

    // MARK: - Body

    var body: some View {
        ZStack {
            // Deep space + starfield
            StarfieldBackground()

            // Main Canvas — constellation rendering
            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                Canvas { context, size in
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    drawScene(context: context, size: size, time: time)
                }
                .gesture(combinedGesture)
            }
            .ignoresSafeArea()

            // UI Overlays
            VStack(spacing: 0) {
                mapHeader
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                Spacer()
                legendBar
                    .padding(.bottom, 8)
            }

            // Glassmorphic detail card — slides up from bottom
            if let word = selectedWord, showDetail {
                detailCard(word: word)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .preferredColorScheme(.dark)
        .onDisappear { tourTimer?.invalidate() }
    }

    // MARK: - Scene Drawing

    private func drawScene(context: GraphicsContext, size: CGSize, time: Double) {
        let margin: CGFloat = 50

        // 1) Constellation lines (Static, subtle)
        drawConstellationLines(context: context, size: size, margin: margin)

        // 2) Constellation labels
        drawConstellationLabels(context: context, size: size, margin: margin)

        // 3) Stars with subtle breathing + mastery colors
        drawStars(context: context, size: size, time: time, margin: margin)

        // 4) Tap burst effect
        drawBurst(context: context, size: size, time: time)
    }

    // MARK: - 1) Constellation Lines

    private func drawConstellationLines(context: GraphicsContext, size: CGSize, margin: CGFloat) {
        for constellation in Constellation.allCases {
            let members = allWords.filter { $0.constellation == constellation }
            guard members.count >= 2 else { continue }

            let color = VocabTheme.constellationColor(for: constellation)

            for i in 0..<(members.count - 1) {
                let a = starPosition(for: members[i], in: size, margin: margin)
                let b = starPosition(for: members[i + 1], in: size, margin: margin)

                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                context.stroke(path, with: .color(color.opacity(0.15)), lineWidth: 1.0)
            }
        }
    }

    // MARK: - 2) Constellation Labels

    private func drawConstellationLabels(context: GraphicsContext, size: CGSize, margin: CGFloat) {
        for constellation in Constellation.allCases {
            let members = allWords.filter { $0.constellation == constellation }
            guard !members.isEmpty else { continue }

            let centroid = members.reduce(CGPoint.zero) { acc, w in
                let p = starPosition(for: w, in: size, margin: margin)
                return CGPoint(x: acc.x + p.x / CGFloat(members.count),
                               y: acc.y + p.y / CGFloat(members.count))
            }

            let color = VocabTheme.constellationColor(for: constellation)
            let label = Text(constellation.subtitle.uppercased())
                .font(.system(size: max(8, 10 * scale), weight: .medium, design: .monospaced))
                .foregroundColor(color.opacity(0.6))

            context.draw(context.resolve(label), at: CGPoint(x: centroid.x, y: centroid.y - 22 * scale))
        }
    }

    // MARK: - 3) Breathing Stars (Subtle)

    private func drawStars(context: GraphicsContext, size: CGSize, time: Double, margin: CGFloat) {
        for word in allWords {
            let pos = starPosition(for: word, in: size, margin: margin)
            let mastery = word.masteryLevel
            // Use mastery color for the star itself, as requested
            let color = VocabTheme.masteryColor(for: mastery)
            
            let seed = Double(abs(word.text.hashValue % 1000))

            // Subtle Breathing
            let breathPhase = sin(time * (0.8 + seed * 0.002) + seed * 0.5)
            // Reduced pulse intensity: 0.95 to 1.05 range
            let breathScale = 0.95 + 0.05 * breathPhase

            // Base sizes per mastery
            let baseRadius: CGFloat = switch mastery {
            case .novice:   2.5
            case .familiar: 4.0
            case .mastered: 6.0
            }
            let radius = baseRadius * breathScale * max(0.8, scale * 0.7)

            let isSelected = word.id == selectedWord?.id

            // Mastered: full corona glow with rays
            if mastery == .mastered {
                // Outer corona
                let coronaSize = radius * 5
                let coronaPulse = 0.5 + 0.2 * sin(time * 1.5 + seed) // Subtle pulse
                context.fill(
                    Circle().path(in: CGRect(x: pos.x - coronaSize/2, y: pos.y - coronaSize/2, width: coronaSize, height: coronaSize)),
                    with: .color(color.opacity(0.12 * coronaPulse))
                )

                // Inner halo
                let haloSize = radius * 3.0
                context.fill(
                    Circle().path(in: CGRect(x: pos.x - haloSize/2, y: pos.y - haloSize/2, width: haloSize, height: haloSize)),
                    with: .color(color.opacity(0.25 * coronaPulse))
                )
            }
            // Familiar: soft halo
            else if mastery == .familiar {
                let haloSize = radius * 3
                let haloPulse = 0.5 + 0.3 * sin(time * 1.0 + seed)
                context.fill(
                    Circle().path(in: CGRect(x: pos.x - haloSize/2, y: pos.y - haloSize/2, width: haloSize, height: haloSize)),
                    with: .color(color.opacity(0.15 * haloPulse))
                )
            }

            // Star core
            let coreAlpha: Double = switch mastery {
            case .novice:   0.6
            case .familiar: 0.85
            case .mastered: 1.0
            }

            context.fill(
                Circle().path(in: CGRect(x: pos.x - radius, y: pos.y - radius, width: radius * 2, height: radius * 2)),
                with: .color(color.opacity(coreAlpha))
            )

            // Bright white center for all (gives "star" look)
            let inner = radius * 0.5
            context.fill(
                Circle().path(in: CGRect(x: pos.x - inner, y: pos.y - inner, width: inner * 2, height: inner * 2)),
                with: .color(.white.opacity(0.9))
            )

            // Selection ring
            if isSelected {
                let ringR = radius * 2.8
                let ringPulse = 0.5 + 0.5 * sin(time * 3.0)
                context.stroke(
                    Circle().path(in: CGRect(x: pos.x - ringR, y: pos.y - ringR, width: ringR * 2, height: ringR * 2)),
                    with: .color(VocabTheme.starlight.opacity(0.6 + 0.4 * ringPulse)),
                    lineWidth: 1.5
                )
            }
        }
    }

    // MARK: - 4) Tap Burst

    private func drawBurst(context: GraphicsContext, size: CGSize, time: Double) {
        guard let loc = burstLocation else { return }
        let age = Date().timeIntervalSince(burstTime)
        guard age < 0.8 else { return }

        let progress = age / 0.8
        let radius = CGFloat(progress) * 60
        let alpha = (1.0 - progress) * 0.6

        // Expanding ring
        context.stroke(
            Circle().path(in: CGRect(x: loc.x - radius, y: loc.y - radius, width: radius * 2, height: radius * 2)),
            with: .color(VocabTheme.starlight.opacity(alpha)),
            lineWidth: 1.5 * CGFloat(1.0 - progress)
        )

        // Particle burst (8 directions)
        for i in 0..<8 {
            let angle = Double(i) * .pi / 4 + time * 0.5
            let dist = CGFloat(progress) * 45
            let px = loc.x + cos(angle) * dist
            let py = loc.y + sin(angle) * dist
            context.fill(
                Circle().path(in: CGRect(x: px - 1.5, y: py - 1.5, width: 3, height: 3)),
                with: .color(VocabTheme.starlight.opacity(alpha * 0.8))
            )
        }
    }

    // MARK: - Positioning with Rotation

    private func starPosition(for word: VocabWord, in size: CGSize, margin: CGFloat) -> CGPoint {
        let usable = CGSize(width: size.width - margin * 2, height: size.height - margin * 2)
        let rawX = margin + word.embeddingX * usable.width
        let rawY = margin + word.embeddingY * usable.height

        // Center coordinates
        let centerX = size.width / 2
        let centerY = size.height / 2

        // Apply scale
        let dx = (rawX - centerX) * scale
        let dy = (rawY - centerY) * scale

        // Apply Rotation
        let theta = rotation.radians
        let xRot = Double(dx) * cos(theta) - Double(dy) * sin(theta)
        let yRot = Double(dx) * sin(theta) + Double(dy) * cos(theta)

        // Apply Offset
        let finalX = centerX + CGFloat(xRot) + offset.width
        let finalY = centerY + CGFloat(yRot) + offset.height

        return CGPoint(x: finalX, y: finalY)
    }

    // MARK: - Gestures

    private var combinedGesture: some Gesture {
        SimultaneousGesture(
            SimultaneousGesture(panGesture, zoomGesture),
            rotationGesture
        )
        .simultaneously(with: tapGesture)
    }

    private var panGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard !isAnimatingCamera else { return }
                offset = CGSize(
                    width: lastOffset.width + value.translation.width,
                    height: lastOffset.height + value.translation.height
                )
            }
            .onEnded { _ in
                lastOffset = offset
                if isTourActive { stopTour() }
            }
    }

    private var zoomGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                guard !isAnimatingCamera else { return }
                scale = max(0.4, min(5.0, lastScale * value))
            }
            .onEnded { value in
                lastScale = scale
                if isTourActive { stopTour() }
            }
    }
    
    private var rotationGesture: some Gesture {
         RotationGesture()
             .onChanged { angle in
                 guard !isAnimatingCamera else { return }
                 rotation = lastRotation + angle
             }
             .onEnded { angle in
                 lastRotation = rotation
                 if isTourActive { stopTour() }
             }
     }

    private var tapGesture: some Gesture {
        SpatialTapGesture()
            .onEnded { value in
                handleTap(at: value.location)
            }
    }

    // MARK: - Tap Handling

    private func handleTap(at location: CGPoint) {
        let size = UIScreen.main.bounds.size
        let margin: CGFloat = 50

        // 1. Check star tap
        let tapRadius: CGFloat = 40 // Fixed touch target
        var closest: VocabWord? = nil
        var closestDist: CGFloat = .infinity

        for word in allWords {
            let pos = starPosition(for: word, in: size, margin: margin)
            let dist = hypot(pos.x - location.x, pos.y - location.y)
            if dist < tapRadius && dist < closestDist {
                closest = word
                closestDist = dist
            }
        }

        if let found = closest {
            // Tap burst
            let pos = starPosition(for: found, in: size, margin: margin)
            burstLocation = pos
            burstTime = Date()

            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                selectedWord = found
                showDetail = true
            }
            HapticManager.shared.playStarTapHaptic()
            return
        }

        // 2. Check label tap
        for constellation in Constellation.allCases {
            let members = allWords.filter { $0.constellation == constellation }
            guard !members.isEmpty else { continue }

            let centroid = members.reduce(CGPoint.zero) { acc, w in
                let p = starPosition(for: w, in: size, margin: margin)
                return CGPoint(x: acc.x + p.x / CGFloat(members.count),
                               y: acc.y + p.y / CGFloat(members.count))
            }

            let labelY = centroid.y - 22 * scale
            let dist = hypot(centroid.x - location.x, labelY - location.y)

            if dist < 60 {
                zoomToConstellation(constellation, in: size, margin: margin)
                HapticManager.shared.playStarTapHaptic()
                return
            }
        }

        // 3. Dismiss
        if showDetail {
            withAnimation(.spring(response: 0.3)) {
                showDetail = false
                selectedWord = nil
            }
        }
    }

    // MARK: - Camera Animation (Zoom/Tour)

    private func zoomToConstellation(_ constellation: Constellation, in size: CGSize, margin: CGFloat) {
        let members = allWords.filter { $0.constellation == constellation }
        guard !members.isEmpty else { return }

        // Find centroid and bounds in UNTRANSFORMED space
        // We can't easily calculate bounding box with rotation support without matrix math.
        // Simplified approach: Reset rotation to 0 for tour/zoom, or animate to specific rotation.
        // For simplicity and stability, we animate rotation to 0 when zooming to a cluster.
        
        let usable = CGSize(width: size.width - margin * 2, height: size.height - margin * 2)
        let xs = members.map { margin + $0.embeddingX * usable.width }
        let ys = members.map { margin + $0.embeddingY * usable.height }

        guard let minX = xs.min(), let maxX = xs.max(),
              let minY = ys.min(), let maxY = ys.max() else { return }

        let centerX = (minX + maxX) / 2
        let centerY = (minY + maxY) / 2

        let spanX = max(maxX - minX, 60) + 100
        let spanY = max(maxY - minY, 60) + 150

        let zoomX = size.width / spanX
        let zoomY = size.height / spanY
        let newScale = min(zoomX, zoomY, 3.5)

        // Calculate offset to center this point at scale
        // Formula: TargetOffset = CenterScreen - (ContentPoint * Scale)
        // Since our raw content is centered at Screen/2, ContentPoint relative to center is (centerX - screenW/2).
        
        let screenCenter = size.width / 2 // assuming square-ish logic or just center
        let newOffsetW = -(centerX - size.width/2) * newScale
        let newOffsetH = -(centerY - size.height/2) * newScale

        animateCamera(offset: CGSize(width: newOffsetW, height: newOffsetH), scale: newScale, rotation: .zero)
    }

    private func animateCamera(offset: CGSize, scale: CGFloat, rotation: Angle) {
        isAnimatingCamera = true
        withAnimation(.spring(response: 1.2, dampingFraction: 0.8)) {
            self.scale = scale
            self.offset = offset
            self.rotation = rotation
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            self.lastScale = scale
            self.lastOffset = offset
            self.lastRotation = rotation
            self.isAnimatingCamera = false
        }
    }

    private func resetCamera() {
        animateCamera(offset: .zero, scale: 1.0, rotation: .zero)
    }

    // MARK: - Auto Tour

    private func startTour() {
        let constellations = Constellation.allCases
        guard !constellations.isEmpty else { return }

        isTourActive = true
        tourIndex = 0

        let size = UIScreen.main.bounds.size
        zoomToConstellation(constellations[0], in: size, margin: 50)

        tourTimer = Timer.scheduledTimer(withTimeInterval: 3.5, repeats: true) { _ in
            tourIndex += 1
            if tourIndex >= constellations.count {
                tourIndex = 0
                stopTour()
                resetCamera()
                return
            }
            let next = constellations[tourIndex]
            let size = UIScreen.main.bounds.size
            zoomToConstellation(next, in: size, margin: 50)
        }
    }

    private func stopTour() {
        tourTimer?.invalidate()
        tourTimer = nil
        isTourActive = false
    }

    // MARK: - UI Components

    private var mapHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("THE OBSERVATORY")
                    .font(VocabTheme.monoFont(size: 9))
                    .foregroundStyle(VocabTheme.dust.opacity(0.6))
                    .tracking(3)

                let masteredCount = allWords.filter { $0.masteryLevel == .mastered }.count
                Text("\(masteredCount) of \(allWords.count) stars lit")
                    .font(VocabTheme.monoFont(size: 10))
                    .foregroundStyle(VocabTheme.dust.opacity(0.5))
            }

            Spacer()

            Button {
                if isTourActive {
                    stopTour()
                    resetCamera()
                } else {
                    startTour()
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: isTourActive ? "stop.fill" : "play.fill")
                        .font(.caption2)
                    Text(isTourActive ? "Stop" : "Tour")
                        .font(VocabTheme.monoFont(size: 10))
                }
                .foregroundStyle(isTourActive ? VocabTheme.corona : VocabTheme.starlight)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isTourActive ? VocabTheme.corona.opacity(0.15) : VocabTheme.starlight.opacity(0.1))
                )
                .glassEffect(.regular, in: .capsule)
            }

            if scale != 1.0 || offset != .zero {
                Button {
                    stopTour()
                    resetCamera()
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
                        Image(systemName: word.constellation.icon)
                            .font(.caption2)
                        Text(word.constellation.rawValue)
                            .font(VocabTheme.monoFont(size: 10))
                    }
                    .foregroundStyle(VocabTheme.constellationColor(for: word.constellation))

                    Spacer()

                    HStack(spacing: 5) {
                        Image(systemName: word.masteryLevel.icon)
                            .font(.caption2)
                        Text(word.masteryLevel.rawValue)
                            .font(VocabTheme.monoFont(size: 10))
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
                        Image(systemName: "scroll")
                            .font(.caption2)
                        Text(word.etymology)
                            .font(VocabTheme.monoFont(size: 10))
                    }
                    .foregroundStyle(VocabTheme.corona.opacity(0.7))
                }
                
                Button {
                    PronunciationManager.shared.pronounce(word.text)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.caption)
                        Text("Pronounce")
                            .font(VocabTheme.monoFont(size: 11))
                    }
                    .foregroundStyle(VocabTheme.nebula)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        Capsule().fill(VocabTheme.nebula.opacity(0.12))
                    )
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
        .onTapGesture { } // Consume taps
    }
}

