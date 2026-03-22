import SwiftUI

/// The iconic iPod click wheel.
///
/// Outer ring: rotary gesture → scroll; four tap zones → buttons.
/// Inner circle: center button (select).
struct ClickWheelView: View {
    let onMenu:      () -> Void
    let onForward:   () -> Void
    let onBackward:  () -> Void
    let onPlayPause: () -> Void
    let onCenter:    () -> Void
    let onScroll:    (CGFloat) -> Void   // radians delta (+ = CW = down)

    // Haptic / visual feedback
    @State private var pressedZone: WheelZone? = nil
    @State private var lastAngle: CGFloat? = nil

    var body: some View {
        GeometryReader { geo in
            let size   = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: size / 2, y: size / 2)
            let outerR = size / 2
            let centerR = size * 0.21   // radius of the center button

            ZStack {
                // ── Outer wheel body ──────────────────────────────────────
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.22), Color(white: 0.13)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(Circle().stroke(Color(white: 0.38), lineWidth: 1.5))

                // Zone-press highlight
                if let zone = pressedZone {
                    zone.highlightShape(size: size)
                        .fill(Color.white.opacity(0.12))
                }

                // ── Button labels ─────────────────────────────────────────
                buttonLabel("MENU", font: .system(size: size * 0.062, weight: .bold), offset: CGSize(width: 0, height: -size * 0.36))
                buttonLabel(image: "forward.end.fill",  size: size * 0.09, offset: CGSize(width:  size * 0.36, height: 0))
                buttonLabel(image: "backward.end.fill", size: size * 0.09, offset: CGSize(width: -size * 0.36, height: 0))
                buttonLabel(image: "playpause.fill",    size: size * 0.09, offset: CGSize(width: 0, height:  size * 0.36))

                // ── Center button ─────────────────────────────────────────
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(white: 0.28), Color(white: 0.17)],
                            center: .center,
                            startRadius: 0,
                            endRadius: centerR
                        )
                    )
                    .overlay(Circle().stroke(Color(white: 0.36), lineWidth: 1))
                    .frame(width: centerR * 2, height: centerR * 2)
                    .scaleEffect(pressedZone == .center ? 0.94 : 1.0)
                    .animation(.spring(response: 0.15), value: pressedZone)
            }
            .frame(width: size, height: size)
            // ── Gesture recogniser ────────────────────────────────────────
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { value in
                        let loc = value.location
                        let dx = loc.x - center.x
                        let dy = loc.y - center.y
                        let dist = hypot(dx, dy)

                        // Inside center button — just visual feedback
                        if dist <= centerR {
                            pressedZone = .center
                            lastAngle = nil
                            return
                        }

                        // Outside wheel — ignore
                        if dist > outerR { lastAngle = nil; return }

                        // On the ring — track rotation
                        pressedZone = nil
                        let angle = atan2(dy, dx)
                        if let last = lastAngle {
                            var delta = angle - last
                            if delta >  .pi { delta -= 2 * .pi }
                            if delta < -.pi { delta += 2 * .pi }
                            onScroll(delta)
                        }
                        lastAngle = angle
                    }
                    .onEnded { value in
                        defer {
                            lastAngle = nil
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                                pressedZone = nil
                            }
                        }

                        let loc   = value.startLocation   // use start for zone detection
                        let dx    = loc.x - center.x
                        let dy    = loc.y - center.y
                        let dist  = hypot(dx, dy)
                        let drag  = hypot(value.translation.width, value.translation.height)

                        // Only fire button tap if it was a short drag (< 12 pt)
                        guard drag < 12 else { return }

                        if dist <= centerR {
                            pressedZone = .center
                            triggerHaptic()
                            onCenter()
                            return
                        }

                        if dist <= outerR {
                            let angle = atan2(dy, dx)   // [-π, π], 0 = right (3 o'clock)
                            let zone  = WheelZone.from(angle: angle)
                            pressedZone = zone
                            triggerHaptic()
                            switch zone {
                            case .top:    onMenu()
                            case .right:  onForward()
                            case .bottom: onPlayPause()
                            case .left:   onBackward()
                            case .center: onCenter()
                            }
                        }
                    }
            )
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Helpers

    private func buttonLabel(_ text: String, font: Font, offset: CGSize) -> some View {
        Text(text)
            .font(font)
            .foregroundColor(.white.opacity(0.72))
            .offset(offset)
    }

    private func buttonLabel(image name: String, size: CGFloat, offset: CGSize) -> some View {
        Image(systemName: name)
            .font(.system(size: size))
            .foregroundColor(.white.opacity(0.72))
            .offset(offset)
    }

    private func triggerHaptic() {
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred()
    }
}

// MARK: - Wheel Zone

private enum WheelZone: Equatable {
    case top, right, bottom, left, center

    /// Map atan2 angle (standard math: 0=right, CCW positive) to zone.
    static func from(angle: CGFloat) -> WheelZone {
        // Convert to [0, 2π) clockwise from 12 o'clock:
        //   atan2 gives: top=-π/2, right=0, bottom=π/2, left=±π
        let a = angle  // in [-π, π]
        if a >= -3 * .pi / 4 && a < -1 * .pi / 4 { return .top    }
        if a >= -1 * .pi / 4 && a <  1 * .pi / 4 { return .right  }
        if a >=  1 * .pi / 4 && a <  3 * .pi / 4 { return .bottom }
        return .left
    }

    /// Wedge highlight shape for pressed state.
    func highlightShape(size: CGFloat) -> some Shape {
        WedgeShape(zone: self, size: size)
    }
}

// MARK: - Wedge Shape (press highlight)

private struct WedgeShape: Shape {
    let zone: WheelZone
    let size: CGFloat

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerR = size / 2
        let innerR = size * 0.21

        let (start, end) = angles(for: zone)

        var p = Path()
        p.addArc(center: center, radius: outerR, startAngle: .radians(start), endAngle: .radians(end), clockwise: false)
        p.addArc(center: center, radius: innerR, startAngle: .radians(end),   endAngle: .radians(start), clockwise: true)
        p.closeSubpath()
        return p
    }

    private func angles(for zone: WheelZone) -> (CGFloat, CGFloat) {
        // atan2 convention: 0=right, π/2=down, -π/2=up
        switch zone {
        case .top:    return (-.pi * 3/4, -.pi / 4)
        case .right:  return (-.pi / 4,   .pi / 4)
        case .bottom: return ( .pi / 4,   .pi * 3/4)
        case .left:   return ( .pi * 3/4,  .pi * 5/4)
        case .center: return (0, 2 * .pi)
        }
    }
}
