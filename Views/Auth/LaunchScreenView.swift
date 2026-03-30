// LaunchScreenView.swift
// Itinerizer
// Shown while checking auth session on launch

import SwiftUI

struct LaunchScreenView: View {
    @State private var opacity: Double = 0.6
    
    var body: some View {
        ZStack {
            Color.itBackground
                .ignoresSafeArea()
            
            VStack(spacing: ITSpacing.lg) {
                Text("✈️")
                    .font(.system(size: 64))
                
                Text("Itinerizer")
                    .font(ITFont.screenTitle)
                    .foregroundColor(.itPrimaryText)
            }
            .opacity(opacity)
            .onAppear {
                // FIX: use spring animation per design spec (no easeInOut anywhere)
                withAnimation(.spring(response: 1.0, dampingFraction: 0.6).repeatForever(autoreverses: true)) {
                    opacity = 1.0
                }
            }
        }
    }
}
