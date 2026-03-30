// AuthViewModel.swift
// Itinerizer
// Handles authentication state, sign-in, and profile setup

import SwiftUI
import Supabase
import AuthenticationServices

@MainActor
final class AuthViewModel: ObservableObject {
    
    @Published var authState: AuthState = .loading
    @Published var userProfile: UserProfile?
    @Published var errorMessage: String?
    @Published var isLoading = false
    
    private let supabase = SupabaseService.shared
    
    // BUG FIX: Store the startup task so it can be cancelled on deinit
    // Prevents state updates firing on a deallocated/orphaned object
    private var startupTask: Task<Void, Never>?

    init() {
        startupTask = Task {
            await checkSession()
        }
    }

    deinit {
        startupTask?.cancel()
    }
    
    // MARK: - Session Check
    
    func checkSession() async {
        do {
            guard let session = await supabase.currentSession else {
                authState = .unauthenticated
                return
            }
            
            // Check if user has a profile
            let profiles: [UserProfile] = try await supabase.fetch(
                from: "profiles",
                filters: ["id": session.user.id.uuidString]
            )
            
            if let profile = profiles.first {
                userProfile = profile
                authState = .authenticated
            } else {
                authState = .needsProfile
            }
        } catch {
            authState = .unauthenticated
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Apple Sign In
    
    func signInWithApple(
        idToken: String,
        nonce: String
    ) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await supabase.client.auth.signInWithIdToken(
                credentials: .init(
                    provider: .apple,
                    idToken: idToken,
                    nonce: nonce
                )
            )
            await checkSession()
        } catch {
            errorMessage = "Sign in failed. Please try again."
        }
    }
    
    // MARK: - Magic Link Email
    
    func signInWithEmail(_ email: String) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await supabase.client.auth.signInWithOTP(
                email: email
            )
        } catch {
            errorMessage = "Could not send magic link. Please try again."
        }
    }
    
    // MARK: - Profile Setup
    
    func createProfile(displayName: String, avatarEmoji: String) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            guard let userId = await supabase.currentUserId else { return }
            let session = await supabase.currentSession
            
            let profile = UserProfile(
                id: userId,
                displayName: displayName,
                avatarEmoji: avatarEmoji,
                email: session?.user.email,
                createdAt: Date()
            )
            
            try await supabase.insert(into: "profiles", values: profile)
            userProfile = profile
            authState = .authenticated
        } catch {
            errorMessage = "Could not create profile. Please try again."
        }
    }
    
    // MARK: - Sign Out
    
    func signOut() async {
        do {
            try await supabase.client.auth.signOut()
            userProfile = nil
            authState = .unauthenticated
        } catch {
            errorMessage = "Could not sign out."
        }
    }
}
