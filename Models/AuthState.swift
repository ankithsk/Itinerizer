// AuthState.swift
// Itinerizer
// Authentication state machine

import Foundation

enum AuthState: Equatable {
    case loading
    case unauthenticated
    case needsProfile
    case authenticated
}
