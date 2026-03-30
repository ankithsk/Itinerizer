// MainTabView.swift
// Itinerizer
// 4-tab navigation shell with blurred material tab bar

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var tripVM: TripViewModel
    @State private var selectedTab: AppTab = .trip
    
    enum AppTab: String, CaseIterable {
        case trip = "Trip"
        case outfits = "Outfits"
        case packing = "Packing"
        case budget = "Budget"
        
        var icon: String {
            switch self {
            case .trip: return "map"
            case .outfits: return "tshirt"
            case .packing: return "checklist"
            case .budget: return "creditcard"
            }
        }
        
        var filledIcon: String {
            switch self {
            case .trip: return "map.fill"
            case .outfits: return "tshirt.fill"
            case .packing: return "checklist.checked"
            case .budget: return "creditcard.fill"
            }
        }
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                TripListView()
                    .environmentObject(tripVM)
            }
            .tag(AppTab.trip)
            .tabItem {
                Label(
                    AppTab.trip.rawValue,
                    systemImage: selectedTab == .trip
                        ? AppTab.trip.filledIcon
                        : AppTab.trip.icon
                )
            }
            
            NavigationStack {
                OutfitsTabView()
            }
            .tag(AppTab.outfits)
            .tabItem {
                Label(
                    AppTab.outfits.rawValue,
                    systemImage: selectedTab == .outfits
                        ? AppTab.outfits.filledIcon
                        : AppTab.outfits.icon
                )
            }
            
            NavigationStack {
                PackingTabView()
            }
            .tag(AppTab.packing)
            .tabItem {
                Label(
                    AppTab.packing.rawValue,
                    systemImage: selectedTab == .packing
                        ? AppTab.packing.filledIcon
                        : AppTab.packing.icon
                )
            }
            
            NavigationStack {
                BudgetTabView()
            }
            .tag(AppTab.budget)
            .tabItem {
                Label(
                    AppTab.budget.rawValue,
                    systemImage: selectedTab == .budget
                        ? AppTab.budget.filledIcon
                        : AppTab.budget.icon
                )
            }
        }
        .tint(.itAccent)
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.configureWithDefaultBackground()
            appearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterial)
            UITabBar.appearance().scrollEdgeAppearance = appearance
            UITabBar.appearance().standardAppearance = appearance
        }
    }
}
