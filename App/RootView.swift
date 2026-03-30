// RootView.swift
// Itinerizer
// Routes between auth and main app based on session state

import SwiftUI

struct RootView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    
    var body: some View {
        Group {
            switch authViewModel.authState {
            case .loading:
                LaunchScreenView()
            case .unauthenticated:
                SignInView()
            case .needsProfile:
                ProfileSetupView()
            case .authenticated:
                MainTabView()
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: authViewModel.authState)
    }
}
