//
//  View+Shimmer.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/30/26.
//

import SwiftUI

struct ShimmerModifier: ViewModifier {
    var active: Bool = true
    var duration: Double = 1.5
    var bounce: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay {
                if active && !reduceMotion {
                    GeometryReader { proxy in
                        let width = proxy.size.width
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: .white.opacity(0.45), location: 0.5),
                                .init(color: .clear, location: 1.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: width * 0.6)
                        .rotationEffect(.degrees(15))
                        .offset(x: phase * width * 1.8)
                        .blendMode(.plusLighter)
                    }
                    .mask(content)
                    .allowsHitTesting(false)
                }
            }
            .onAppear {
                guard active else { return }
                withAnimation(
                    .linear(duration: duration)
                    .repeatForever(autoreverses: bounce)
                ) {
                    phase = 1
                }
            }
    }
}

extension View {
    @ViewBuilder
    func shimmer(active: Bool = true, duration: Double = 1.5, bounce: Bool = false) -> some View {
        modifier(ShimmerModifier(active: active, duration: duration, bounce: bounce))
    }
}
