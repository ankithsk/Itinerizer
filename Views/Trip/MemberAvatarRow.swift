// MemberAvatarRow.swift
// Itinerizer — Phase 2
// Horizontal strip of member avatars shown in TripDayView header.
// Shows emoji avatar + display name tooltip on tap.
// Overlapping circles, up to 5 shown, +N badge for the rest.

import SwiftUI

struct MemberAvatarRow: View {
    let members: [UserProfile]
    let editingIndicators: [UUID: String] // userId → label

    private let avatarSize: CGFloat = 32
    private let overlapOffset: CGFloat = 10
    private let maxVisible = 5

    var body: some View {
        HStack(spacing: 0) {
            // Overlapping avatar stack
            ZStack(alignment: .leading) {
                ForEach(Array(visibleMembers.enumerated()), id: \.element.id) { idx, member in
                    AvatarCircle(
                        member: member,
                        size: avatarSize,
                        isPulsing: editingIndicators[member.id] != nil
                    )
                    .offset(x: CGFloat(idx) * (avatarSize - overlapOffset))
                    .zIndex(Double(visibleMembers.count - idx))
                }

                // +N overflow badge
                if members.count > maxVisible {
                    Text("+\(members.count - maxVisible)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.itSecondaryText)
                        .frame(width: avatarSize, height: avatarSize)
                        .background(Color.itSurface)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.itBackground, lineWidth: 2))
                        .offset(x: CGFloat(maxVisible) * (avatarSize - overlapOffset))
                        .zIndex(0)
                }
            }
            // Total width = (n-1) * (size - overlap) + size
            .frame(
                width: CGFloat(min(members.count, maxVisible + 1)) * (avatarSize - overlapOffset) + overlapOffset,
                height: avatarSize
            )
            .padding(.trailing, ITSpacing.sm)

            // "Editing…" label for the most recent editor
            if let editorId = editingIndicators.keys.first,
               let editor = members.first(where: { $0.id == editorId }),
               let label = editingIndicators[editorId] {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.itAccent)
                        .frame(width: 6, height: 6)
                        .opacity(0.8)
                    Text("\(editor.displayName) \(label)")
                        .font(ITFont.caption)
                        .foregroundColor(.itSecondaryText)
                }
                .transition(.opacity.combined(with: .move(edge: .trailing)))
            }

            Spacer()
        }
        .animation(.itSpring, value: members.count)
        .animation(.itSpring, value: editingIndicators.count)
    }

    private var visibleMembers: [UserProfile] {
        Array(members.prefix(maxVisible))
    }
}

// MARK: - Single avatar circle

private struct AvatarCircle: View {
    let member: UserProfile
    let size: CGFloat
    let isPulsing: Bool

    @State private var pulseScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.itSurface)
                .frame(width: size, height: size)
                .overlay(Circle().stroke(Color.itBackground, lineWidth: 2))

            Text(member.avatarEmoji)
                .font(.system(size: size * 0.55))
        }
        .scaleEffect(pulseScale)
        .onChange(of: isPulsing) { _, pulsing in
            if pulsing {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.5).repeatForever(autoreverses: true)) {
                    pulseScale = 1.12
                }
            } else {
                withAnimation(.itSpring) { pulseScale = 1.0 }
            }
        }
    }
}

// MARK: - Skeleton placeholder

struct SkeletonMemberAvatarRow: View {
    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { idx in
                Circle()
                    .fill(Color.itDivider)
                    .frame(width: 32, height: 32)
                    .overlay(Circle().stroke(Color.itBackground, lineWidth: 2))
                    .offset(x: CGFloat(idx) * -10)
            }
        }
        .shimmer()
    }
}
