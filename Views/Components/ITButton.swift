// ITButton.swift
// Itinerizer
// Primary CTA button — full width, 56pt, accent blue, spring press

import SwiftUI

struct ITButton: View {
    let title: String
    let style: ButtonStyle
    let action: () -> Void
    
    @State private var isPressed = false
    
    enum ButtonStyle {
        case primary
        case secondary
        case destructive
    }
    
    init(
        title: String,
        style: ButtonStyle = .primary,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.style = style
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            Text(title)
                .font(ITFont.button)
                .foregroundColor(foregroundColor)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(backgroundColor)
                .clipShape(RoundedRectangle(cornerRadius: ITRadius.button))
                .overlay(
                    RoundedRectangle(cornerRadius: ITRadius.button)
                        .stroke(borderColor, lineWidth: style == .secondary ? 1 : 0)
                )
        }
        .buttonStyle(SpringButtonStyle())
    }
    
    private var backgroundColor: Color {
        switch style {
        case .primary: return .itAccent
        case .secondary: return .clear
        case .destructive: return .itDestructive
        }
    }
    
    private var foregroundColor: Color {
        switch style {
        case .primary: return .white
        case .secondary: return .itPrimaryText
        case .destructive: return .white
        }
    }
    
    private var borderColor: Color {
        switch style {
        case .secondary: return .itDivider
        default: return .clear
        }
    }
}

// MARK: - Spring Button Style (scale 0.97 on press)

struct SpringButtonStyle: SwiftUI.ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.itSpring, value: configuration.isPressed)
    }
}
