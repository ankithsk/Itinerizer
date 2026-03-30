// SignInView.swift
// Itinerizer
// Authentication screen with Apple Sign In and magic link email

import SwiftUI
import AuthenticationServices
import CryptoKit

struct SignInView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var email = ""
    @State private var showEmailSent = false
    @State private var currentNonce: String?
    
    var body: some View {
        ZStack {
            Color.itBackground
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                Spacer()
                
                // Hero
                VStack(spacing: ITSpacing.md) {
                    Text("✈️")
                        .font(.system(size: 80))
                    
                    Text("Itinerizer")
                        .font(ITFont.screenTitle)
                        .foregroundColor(.itPrimaryText)
                    
                    Text("Plan trips with friends")
                        .font(ITFont.body)
                        .foregroundColor(.itSecondaryText)
                }
                
                Spacer()
                
                // Sign in buttons
                VStack(spacing: ITSpacing.md) {
                    // Apple Sign In
                    SignInWithAppleButton(.signIn) { request in
                        let nonce = randomNonceString()
                        currentNonce = nonce
                        request.requestedScopes = [.email, .fullName]
                        request.nonce = sha256(nonce)
                    } onCompletion: { result in
                        handleAppleSignIn(result)
                    }
                    .signInWithAppleButtonStyle(
                        colorScheme == .dark ? .white : .black
                    )
                    .frame(height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: ITRadius.button))
                    
                    // Divider
                    HStack {
                        Rectangle()
                            .fill(Color.itDivider)
                            .frame(height: 0.5)
                        Text("or")
                            .font(ITFont.caption)
                            .foregroundColor(.itSecondaryText)
                        Rectangle()
                            .fill(Color.itDivider)
                            .frame(height: 0.5)
                    }
                    
                    // Email magic link
                    HStack(spacing: ITSpacing.sm) {
                        TextField("Email address", text: $email)
                            .font(ITFont.body)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .padding(.horizontal, ITSpacing.lg)
                            .frame(height: 56)
                            .background(Color.itSurface)
                            .clipShape(RoundedRectangle(cornerRadius: ITRadius.input))
                            .overlay(
                                RoundedRectangle(cornerRadius: ITRadius.input)
                                    .stroke(Color.itDivider, lineWidth: 1)
                            )
                    }
                    
                    ITButton(title: showEmailSent ? "Check your email" : "Continue with email") {
                        Task {
                            await authViewModel.signInWithEmail(email)
                            showEmailSent = true
                        }
                    }
                    .disabled(email.isEmpty || authViewModel.isLoading)
                }
                .padding(.horizontal, ITSpacing.xl)
                .padding(.bottom, 40)
                
                // Error message
                if let error = authViewModel.errorMessage {
                    Text(error)
                        .font(ITFont.caption)
                        .foregroundColor(.itDestructive)
                        .padding(.bottom, ITSpacing.lg)
                }
            }
        }
    }
    
    @Environment(\.colorScheme) private var colorScheme
    
    // MARK: - Apple Sign In Helpers
    
    private func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = credential.identityToken,
                  let idToken = String(data: tokenData, encoding: .utf8),
                  let nonce = currentNonce else { return }
            
            Task {
                await authViewModel.signInWithApple(idToken: idToken, nonce: nonce)
            }
        case .failure:
            authViewModel.errorMessage = "Apple Sign In was cancelled."
        }
    }
    
    private func randomNonceString(length: Int = 32) -> String {
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length
        while remainingLength > 0 {
            let randoms: [UInt8] = (0 ..< 16).map { _ in
                var random: UInt8 = 0
                _ = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
                return random
            }
            for random in randoms {
                if remainingLength == 0 { break }
                if random < charset.count {
                    result.append(charset[Int(random)])
                    remainingLength -= 1
                }
            }
        }
        return result
    }
    
    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        return hashedData.compactMap { String(format: "%02x", $0) }.joined()
    }
}
