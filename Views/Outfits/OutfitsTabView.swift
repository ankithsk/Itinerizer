// OutfitsTabView.swift
// Itinerizer
// Placeholder for Outfits tab — Phase 5 builds this out

import SwiftUI

struct OutfitsTabView: View {
    var body: some View {
        ZStack {
            Color.itBackground
                .ignoresSafeArea()
            
            EmptyStateView(
                icon: "tshirt",
                title: "Outfit board",
                message: "Select a trip to plan outfits for each day.",
                actionTitle: nil,
                action: nil
            )
        }
        .navigationTitle("Outfits")
    }
}
