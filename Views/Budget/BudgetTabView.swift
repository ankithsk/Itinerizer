// BudgetTabView.swift
// Itinerizer
// Placeholder for Budget tab — Phase 6 builds this out

import SwiftUI

struct BudgetTabView: View {
    var body: some View {
        ZStack {
            Color.itBackground
                .ignoresSafeArea()
            
            EmptyStateView(
                icon: "creditcard",
                title: "Budget tracker",
                message: "Select a trip to track spending and stay on budget.",
                actionTitle: nil,
                action: nil
            )
        }
        .navigationTitle("Budget")
    }
}
