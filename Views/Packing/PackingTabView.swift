// PackingTabView.swift
// Itinerizer
// Placeholder for Packing tab — Phase 6 builds this out

import SwiftUI

struct PackingTabView: View {
    var body: some View {
        ZStack {
            Color.itBackground
                .ignoresSafeArea()
            
            EmptyStateView(
                icon: "checklist",
                title: "Packing list",
                message: "Select a trip to manage your shared packing list.",
                actionTitle: nil,
                action: nil
            )
        }
        .navigationTitle("Packing")
    }
}
