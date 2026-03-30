// EmptyStateView.swift
// Itinerizer
// Reusable empty state — icon, title, message, optional CTA

import SwiftUI

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    let actionTitle: String?
    let action: (() -> Void)?
    
    init(
        icon: String,
        title: String,
        message: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }
    
    var body: some View {
        VStack(spacing: ITSpacing.lg) {
            Image(systemName: icon)
                .font(.system(size: 48, weight: .light))
                .foregroundColor(.itSecondaryText.opacity(0.5))
                .symbolRenderingMode(.hierarchical)
            
            VStack(spacing: ITSpacing.sm) {
                Text(title)
                    .font(ITFont.bodySemibold)
                    .foregroundColor(.itPrimaryText)
                
                Text(message)
                    .font(ITFont.caption)
                    .foregroundColor(.itSecondaryText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 260)
            }
            
            if let actionTitle, let action {
                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    action()
                }) {
                    Text(actionTitle)
                        .font(ITFont.button)
                        .foregroundColor(.itAccent)
                }
                .buttonStyle(SpringButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
