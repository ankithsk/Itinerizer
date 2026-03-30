// TripListView.swift
// Itinerizer — Phase 1 (updated)
// Trip list with navigation to TripDayView, NewTripSheet trigger,
// and N+1 query fix applied.

import SwiftUI

struct TripListView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var tripVM: TripViewModel
    @State private var showNewTrip = false

    var body: some View {
        ZStack {
            Color.itBackground.ignoresSafeArea()

            if tripVM.isLoadingTrips {
                ScrollView {
                    LazyVStack(spacing: ITSpacing.cardGap) {
                        ForEach(0..<3, id: \.self) { _ in SkeletonTripCard() }
                    }
                    .padding(.horizontal, ITSpacing.xl)
                    .padding(.top, ITSpacing.lg)
                }
            } else if tripVM.trips.isEmpty {
                EmptyStateView(
                    icon: "map",
                    title: "No trips yet",
                    message: "Create your first trip and start planning with friends.",
                    actionTitle: "Create Trip"
                ) { showNewTrip = true }
            } else {
                ScrollView {
                    LazyVStack(spacing: ITSpacing.cardGap) {
                        ForEach(tripVM.trips) { trip in
                            NavigationLink(destination:
                                TripDayView(trip: trip)
                                    .environmentObject(tripVM)
                                    .environmentObject(authViewModel)
                            ) {
                                TripCard(trip: trip)
                            }
                            .buttonStyle(SpringButtonStyle())
                        }
                    }
                    .padding(.horizontal, ITSpacing.xl)
                    .padding(.top, ITSpacing.lg)
                    .padding(.bottom, ITSpacing.xxl)
                }
            }
        }
        .navigationTitle("Trips")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { showNewTrip = true }) {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.itAccent)
                }
            }
        }
        .sheet(isPresented: $showNewTrip) {
            NewTripSheet()
                .environmentObject(tripVM)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .task { await tripVM.loadTrips() }
    }
}

// MARK: - Trip Card

struct TripCard: View {
    let trip: Trip

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f
    }()

    private var dateRange: String {
        "\(TripCard.dateFormatter.string(from: trip.startDate)) – \(TripCard.dateFormatter.string(from: trip.endDate))"
    }

    private var daysUntil: String? {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let start = cal.startOfDay(for: trip.startDate)
        let diff = cal.dateComponents([.day], from: today, to: start).day ?? 0
        if diff == 0 { return "Today" }
        if diff > 0 { return "In \(diff) day\(diff == 1 ? "" : "s")" }
        let end = cal.startOfDay(for: trip.endDate)
        if today <= end { return "In progress" }
        return nil
    }

    var body: some View {
        HStack(spacing: ITSpacing.md) {
            // Emoji cover
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(hex: trip.coverColor).opacity(0.15))
                    .frame(width: 52, height: 52)
                Text(trip.coverEmoji)
                    .font(.system(size: 26))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(trip.name)
                    .font(ITFont.bodySemibold)
                    .foregroundColor(.itPrimaryText)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Image(systemName: "mappin.circle")
                        .font(.system(size: 11))
                        .foregroundColor(.itSecondaryText)
                    Text(trip.destination)
                        .font(ITFont.caption)
                        .foregroundColor(.itSecondaryText)
                        .lineLimit(1)
                }

                Text(dateRange)
                    .font(ITFont.caption)
                    .foregroundColor(.itSecondaryText)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.itSecondaryText.opacity(0.4))

                if let label = daysUntil {
                    Text(label)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.itAccent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.itAccent.opacity(0.1))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(ITSpacing.cardPad)
        .background(Color.itSurface)
        .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
        .itCardShadow()
    }
}
