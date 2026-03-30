// ActivityCard.swift
// Itinerizer
// Activity card component per design spec:
// White card, 16pt radius, subtle shadow, 3pt left accent bar

import SwiftUI

struct ActivityCard: View {
    let activity: Activity
    var onTap: (() -> Void)? = nil
    
    @State private var isPressed = false
    
    // BUG FIX: static let — DateFormatter is expensive; creating one per render caused perf regressions
    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }()
    
    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            onTap?()
        }) {
            HStack(spacing: 0) {
                // Left accent bar
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(activity.activityType.color)
                    .frame(width: 3)
                    .padding(.vertical, ITSpacing.sm)
                
                VStack(alignment: .leading, spacing: ITSpacing.xs) {
                    // Title
                    Text(activity.title)
                        .font(ITFont.bodySemibold)
                        .foregroundColor(.itPrimaryText)
                        .lineLimit(2)
                    
                    // Time + Location row
                    HStack(spacing: ITSpacing.sm) {
                        if let startTime = activity.startTime {
                            HStack(spacing: 4) {
                                Image(systemName: "clock")
                                    .font(.system(size: 12))
                                Text(ActivityCard.timeFormatter.string(from: startTime))
                            }
                            .font(ITFont.caption)
                            .foregroundColor(.itSecondaryText)
                        }
                        
                        if let location = activity.location, !location.isEmpty {
                            HStack(spacing: 4) {
                                Image(systemName: "mappin")
                                    .font(.system(size: 12))
                                Text(location)
                                    .lineLimit(1)
                            }
                            .font(ITFont.caption)
                            .foregroundColor(.itSecondaryText)
                        }
                    }
                    
                    // Link preview pill
                    if let url = activity.linkUrl, !url.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "link")
                                .font(.system(size: 11))
                            Text(urlDomain(url))
                                .lineLimit(1)
                        }
                        .font(ITFont.caption)
                        .foregroundColor(.itAccent)
                        .padding(.horizontal, ITSpacing.sm)
                        .padding(.vertical, ITSpacing.xs)
                        .background(Color.itAccent.opacity(0.08))
                        .clipShape(Capsule())
                    }
                }
                .padding(.leading, ITSpacing.md)
                .padding(.vertical, ITSpacing.lg)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.itSecondaryText.opacity(0.5))
                    .padding(.trailing, ITSpacing.lg)
            }
            .background(Color.itSurface)
            .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
            .itCardShadow()
        }
        .buttonStyle(SpringButtonStyle())
    }
    
    private func urlDomain(_ urlString: String) -> String {
        guard let url = URL(string: urlString),
              let host = url.host else { return urlString }
        return host.replacingOccurrences(of: "www.", with: "")
    }
}
