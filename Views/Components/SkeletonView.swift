// SkeletonView.swift
// Itinerizer
// BUG FIX: Replaced .mask(content) with GeometryReader-based overlay + .clipped()
// to avoid double-rendering content (caused double layout pass).

import SwiftUI

struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -300

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        gradient: Gradient(colors: [
                            .clear,
                            Color.white.opacity(0.35),
                            .clear
                        ]),
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 1.5)
                    .offset(x: phase)
                    .onAppear {
                        withAnimation(
                            .linear(duration: 1.4)
                            .repeatForever(autoreverses: false)
                        ) {
                            phase = geo.size.width * 1.5
                        }
                    }
                }
                .clipped()
            )
    }
}

extension View {
    func shimmer() -> some View {
        self.modifier(ShimmerModifier())
    }
}

// MARK: - Skeleton Activity Card

struct SkeletonActivityCard: View {
    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(Color.itDivider)
                .frame(width: 3)
                .padding(.vertical, ITSpacing.sm)

            VStack(alignment: .leading, spacing: ITSpacing.sm) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.itDivider)
                    .frame(width: 180, height: 16)

                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.itDivider)
                    .frame(width: 120, height: 12)
            }
            .padding(.leading, ITSpacing.md)
            .padding(.vertical, ITSpacing.lg)

            Spacer()
        }
        .background(Color.itSurface)
        .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
        .itCardShadow()
        .shimmer()
    }
}

// MARK: - Skeleton Trip Card

struct SkeletonTripCard: View {
    var body: some View {
        HStack(spacing: ITSpacing.md) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.itDivider)
                .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: ITSpacing.xs) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.itDivider)
                    .frame(width: 140, height: 16)

                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.itDivider)
                    .frame(width: 200, height: 12)
            }

            Spacer()
        }
        .padding(ITSpacing.cardPad)
        .background(Color.itSurface)
        .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
        .itCardShadow()
        .shimmer()
    }
}

// MARK: - Skeleton Day Header

struct SkeletonDayHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: ITSpacing.xs) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    RoundedRectangle(cornerRadius: 4).fill(Color.itDivider)
                        .frame(width: 100, height: 22)
                    RoundedRectangle(cornerRadius: 4).fill(Color.itDivider)
                        .frame(width: 70, height: 13)
                }
                Spacer()
                RoundedRectangle(cornerRadius: ITRadius.pill).fill(Color.itDivider)
                    .frame(width: 90, height: 28)
            }
            Rectangle().fill(Color.itDivider).frame(height: 0.5)
        }
        .padding(.horizontal, ITSpacing.xl)
        .padding(.top, ITSpacing.sectionTop)
        .padding(.bottom, ITSpacing.md)
        .shimmer()
    }
}
