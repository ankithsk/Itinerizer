// ProfileSetupView.swift
// Itinerizer
// Post-auth screen for display name and avatar emoji selection

import SwiftUI

struct ProfileSetupView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var displayName = ""
    @State private var selectedEmoji = "😎"
    
    private let emojiOptions = [
        "😎", "🧳", "✈️", "🌴", "🏖️",
        "🗺️", "🎒", "🌎", "🏔️", "🚀",
        "🌸", "🎯", "⛵", "🧭", "🌅"
    ]
    
    var body: some View {
        ZStack {
            Color.itBackground
                .ignoresSafeArea()
            
            VStack(spacing: ITSpacing.xxl) {
                Spacer()
                
                // Avatar emoji picker
                Text(selectedEmoji)
                    .font(.system(size: 72))
                
                VStack(spacing: ITSpacing.sm) {
                    Text("Choose your avatar")
                        .font(ITFont.screenTitle)
                        .foregroundColor(.itPrimaryText)
                    
                    Text("Pick an emoji that represents you")
                        .font(ITFont.body)
                        .foregroundColor(.itSecondaryText)
                }
                
                // Emoji grid
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: ITSpacing.md), count: 5),
                    spacing: ITSpacing.md
                ) {
                    ForEach(emojiOptions, id: \.self) { emoji in
                        Text(emoji)
                            .font(.system(size: 36))
                            .frame(width: 56, height: 56)
                            .background(
                                RoundedRectangle(cornerRadius: ITRadius.card)
                                    .fill(selectedEmoji == emoji ? Color.itAccent.opacity(0.12) : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: ITRadius.card)
                                    .stroke(selectedEmoji == emoji ? Color.itAccent : Color.clear, lineWidth: 2)
                            )
                            .onTapGesture {
                                withAnimation(.itSpring) {
                                    selectedEmoji = emoji
                                }
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            }
                    }
                }
                .padding(.horizontal, ITSpacing.xl)
                
                // Name field
                TextField("Your name", text: $displayName)
                    .font(ITFont.body)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, ITSpacing.lg)
                    .frame(height: 56)
                    .background(Color.itSurface)
                    .clipShape(RoundedRectangle(cornerRadius: ITRadius.input))
                    .overlay(
                        RoundedRectangle(cornerRadius: ITRadius.input)
                            .stroke(Color.itDivider, lineWidth: 1)
                    )
                    .padding(.horizontal, ITSpacing.xl)
                
                Spacer()
                
                // Continue button
                ITButton(title: "Let's go") {
                    Task {
                        await authViewModel.createProfile(
                            displayName: displayName,
                            avatarEmoji: selectedEmoji
                        )
                    }
                }
                .disabled(displayName.trimmingCharacters(in: .whitespaces).isEmpty)
                .padding(.horizontal, ITSpacing.xl)
                .padding(.bottom, 40)
                
                if let error = authViewModel.errorMessage {
                    Text(error)
                        .font(ITFont.caption)
                        .foregroundColor(.itDestructive)
                        .padding(.bottom, ITSpacing.lg)
                }
            }
        }
    }
}
