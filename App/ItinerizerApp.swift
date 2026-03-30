// ItinerizerApp.swift
// Itinerizer
// Entry point — injects AuthViewModel and TripViewModel as environment objects.

import SwiftUI

@main
struct ItinerizerApp: App {
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var tripViewModel = TripViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authViewModel)
                .environmentObject(tripViewModel)
        }
    }
}
