// TripViewModel.swift
// Itinerizer — Phase 1
// Central state manager for trips, days, and activities.
// Owns all fetch/create/update/delete logic so Views stay thin.

import SwiftUI
import Supabase

@MainActor
final class TripViewModel: ObservableObject {

    // MARK: - Published State

    @Published var trips: [Trip] = []
    @Published var selectedTrip: Trip?
    @Published var days: [TripDay] = []
    @Published var activitiesByDay: [UUID: [Activity]] = [:]
    @Published var isLoadingTrips = false
    @Published var isLoadingDays = false
    @Published var errorMessage: String?

    private let db = SupabaseService.shared

    // MARK: - Trips

    func loadTrips() async {
        isLoadingTrips = true
        errorMessage = nil
        defer { isLoadingTrips = false }
        do {
            guard let userId = await db.currentUserId else { return }
            let memberships: [TripMember] = try await db.fetch(
                from: "trip_members",
                filters: ["user_id": userId.uuidString.lowercased()]
            )
            let ids = memberships.map { $0.tripId.uuidString.lowercased() }
            guard !ids.isEmpty else { trips = []; return }
            trips = try await db.fetchIn(
                from: "trips", column: "id", values: ids,
                orderBy: "start_date", ascending: true
            )
        } catch {
            errorMessage = "Couldn't load trips."
        }
    }

    func createTrip(
        name: String, destination: String,
        startDate: Date, endDate: Date,
        coverEmoji: String, coverColor: String
    ) async throws -> Trip {
        guard let userId = await db.currentUserId else {
            throw AppError.notAuthenticated
        }
        let trip = Trip(
            id: UUID(), name: name, destination: destination,
            startDate: startDate, endDate: endDate,
            coverEmoji: coverEmoji, coverColor: coverColor,
            createdBy: userId, createdAt: Date()
        )
        let saved: Trip = try await db.insertAndReturn(into: "trips", values: trip)

        // Auto-generate TripDay rows from date range
        try await generateDays(for: saved)

        // Add creator as member
        let member = TripMember(
            id: UUID(), tripId: saved.id, userId: userId,
            role: .creator, joinedAt: Date()
        )
        try await db.insert(into: "trip_members", values: member)

        trips.append(saved)
        trips.sort { $0.startDate < $1.startDate }
        return saved
    }

    private func generateDays(for trip: Trip) async throws {
        var current = trip.startDate
        var dayNumber = 1
        let cal = Calendar.current
        while current <= trip.endDate {
            let day = TripDay(
                id: UUID(), tripId: trip.id,
                date: current, dayNumber: dayNumber, notes: nil
            )
            try await db.insert(into: "trip_days", values: day)
            current = cal.date(byAdding: .day, value: 1, to: current)!
            dayNumber += 1
        }
    }

    // MARK: - Days

    /// Called when leaving a trip so the next trip starts clean
    func clearDays() {
        days = []
        activitiesByDay = [:]
    }

    func loadDays(for trip: Trip) async {
        // FIX: skip full reload if we already have days for this trip loaded
        // (avoids wiping activitiesByDay on every back-nav re-appear)
        if let firstDay = days.first, firstDay.tripId == trip.id {
            return
        }
        isLoadingDays = true
        activitiesByDay = [:]
        defer { isLoadingDays = false }
        do {
            let loaded: [TripDay] = try await db.fetch(
                from: "trip_days",
                filters: ["trip_id": trip.id.uuidString.lowercased()],
                orderBy: "day_number", ascending: true
            )
            days = loaded
            // Kick off parallel activity loads
            await withTaskGroup(of: Void.self) { group in
                for day in loaded {
                    group.addTask { await self.loadActivities(for: day.id) }
                }
            }
        } catch {
            errorMessage = "Couldn't load itinerary."
        }
    }

    func updateDayNotes(_ day: TripDay, notes: String) async {
        var updated = day
        updated.notes = notes
        do {
            try await db.update(
                table: "trip_days", values: updated,
                matchColumn: "id", matchValue: day.id.uuidString
            )
            if let idx = days.firstIndex(where: { $0.id == day.id }) {
                days[idx] = updated
            }
        } catch { errorMessage = "Couldn't save notes." }
    }

    // MARK: - Activities

    func loadActivities(for dayId: UUID) async {
        do {
            let loaded: [Activity] = try await db.fetch(
                from: "activities",
                filters: ["day_id": dayId.uuidString.lowercased()],
                orderBy: "sort_order", ascending: true
            )
            activitiesByDay[dayId] = loaded
        } catch { /* silently ignore per-day failures */ }
    }

    func addActivity(_ activity: Activity) async {
        do {
            let saved: Activity = try await db.insertAndReturn(into: "activities", values: activity)
            var list = activitiesByDay[activity.dayId] ?? []
            list.append(saved)
            activitiesByDay[activity.dayId] = list
        } catch { errorMessage = "Couldn't add activity." }
    }

    func updateActivity(_ activity: Activity) async {
        do {
            try await db.update(
                table: "activities", values: activity,
                matchColumn: "id", matchValue: activity.id.uuidString
            )
            guard var list = activitiesByDay[activity.dayId],
                  let idx = list.firstIndex(where: { $0.id == activity.id }) else { return }
            list[idx] = activity
            activitiesByDay[activity.dayId] = list
        } catch { errorMessage = "Couldn't update activity." }
    }

    func deleteActivity(_ activity: Activity) async {
        do {
            try await db.delete(
                from: "activities",
                matchColumn: "id", matchValue: activity.id.uuidString
            )
            activitiesByDay[activity.dayId]?.removeAll { $0.id == activity.id }
        } catch { errorMessage = "Couldn't delete activity." }
    }

    /// Reorder activities for a day — updates sort_order on all affected rows
    func reorderActivities(dayId: UUID, from source: IndexSet, to destination: Int) async {
        guard var list = activitiesByDay[dayId] else { return }
        list.move(fromOffsets: source, toOffset: destination)
        // Update sort_order locally first (optimistic)
        for (i, var activity) in list.enumerated() {
            activity.sortOrder = i
            list[i] = activity
        }
        activitiesByDay[dayId] = list
        // Persist each changed sort_order
        await withTaskGroup(of: Void.self) { group in
            for activity in list {
                group.addTask {
                    try? await self.db.update(
                        table: "activities", values: activity,
                        matchColumn: "id", matchValue: activity.id.uuidString
                    )
                }
            }
        }
    }
}

// MARK: - App Errors

enum AppError: LocalizedError {
    case notAuthenticated
    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "You must be signed in."
        }
    }
}
