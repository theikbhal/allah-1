import SwiftUI

struct Particle: Identifiable {
    let id = UUID()
    let x: CGFloat
    let delay: Double
    let color: Color
    let size: CGFloat
    let rot: Double
}

struct ConfettiView: View {
    @State private var fall = false
    private let parts: [Particle] = (0..<60).map { _ in
        Particle(x: CGFloat.random(in: -380...380),
                 delay: Double.random(in: 0...0.8),
                 color: [Color.yellow, .orange, .green, .mint, .pink, .cyan, .white].randomElement()!,
                 size: CGFloat.random(in: 6...12),
                 rot: Double.random(in: 0...360))
    }

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .top) {
                ForEach(parts) { p in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(p.color)
                        .frame(width: p.size, height: p.size * 1.6)
                        .rotationEffect(.degrees(fall ? p.rot + 540 : p.rot))
                        .offset(x: p.x, y: fall ? g.size.height + 40 : -40)
                        .opacity(fall ? 0.1 : 1)
                        .animation(.easeIn(duration: 2.4).delay(p.delay), value: fall)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .allowsHitTesting(false)
        .onAppear { fall = true }
    }
}

struct PulseEmoji: View {
    let emoji: String
    @State private var pulse = false
    var body: some View {
        Text(emoji)
            .font(.system(size: 72))
            .scaleEffect(pulse ? 1.08 : 0.94)
            .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: pulse)
            .onAppear { pulse = true }
    }
}
