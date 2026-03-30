// SupabaseConfig.swift
// Itinerizer
// Supabase project configuration — replace with your actual keys

import Foundation

enum SupabaseConfig {
    static let projectURL = URL(string: "https://fafhiwfsefflfzewcwfh.supabase.co")!
    static let anonKey = "sb_publishable_2iSoflStF9rSBXRKgoSM1g_236f8JH-"
    
    // Storage bucket names
    static let outfitImagesBucket = "outfit-images"
    static let attachmentsBucket = "attachments"
}
