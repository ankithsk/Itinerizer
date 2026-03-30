// RealtimeManager.swift
// Itinerizer — Phase 2
// Manages Supabase Realtime subscriptions for a single trip.
// Applies diffs directly to TripViewModel — never reloads entire lists.
// One channel per table, all cleaned up on deinit / trip change.

import Foundation
import Supabase

@MainActor
final class RealtimeManager: ObservableObject {

    // Presence: which user IDs are currently viewing the trip
    @Published var activeMemberIds: Set<UUID> = []
    @Published var editingIndicators: [UUID: String] = [:]  // userId → "Editing…"

    private var channels: [RealtimeChannelV2] = []
    private let db = SupabaseService.shared
    private weak var tripVM: TripViewModel?

    init() {}

    // MARK: - Start / Stop

    func startListening(to trip: Trip, tripVM: TripViewModel) async {
        self.tripVM = tripVM
        await stopListening() // clean up any prior subscriptions

        await subscribeActivities(tripId: trip.id)
        await subscribeDays(tripId: trip.id)
        await subscribeMembers(tripId: trip.id)
    }

    func stopListening() async {
        for channel in channels {
            await db.unsubscribe(channel)
        }
        channels.removeAll()
        activeMemberIds.removeAll()
        editingIndicators.removeAll()
    }

    // MARK: - Activities subscription

    private func subscribeActivities(tripId: UUID) async {
        let channel = db.client.realtimeV2.channel("activities:\(tripId.uuidString)")

        let changes = channel.postgresChange(AnyAction.self, schema: "public", table: "activities")

        Task { [weak self] in
            await channel.subscribe()
            for await change in changes {
                guard let self else { return }
                await self.handleActivityChange(change)
            }
        }
        channels.append(channel)
    }

    private func handleActivityChange(_ change: AnyAction) async {
        guard let vm = tripVM else { return }

        switch change {
        case .insert(let action):
            if let activity = try? action.decodeRecord(as: Activity.self, decoder: .itDecoder) {
                // Only apply if this day is already loaded (avoid phantom inserts)
                guard vm.activitiesByDay[activity.dayId] != nil else { return }
                var list = vm.activitiesByDay[activity.dayId] ?? []
                // Idempotent: skip if already present
                guard !list.contains(where: { $0.id == activity.id }) else { return }
                list.append(activity)
                list.sort { $0.sortOrder < $1.sortOrder }
                vm.activitiesByDay[activity.dayId] = list
            }

        case .update(let action):
            if let activity = try? action.decodeRecord(as: Activity.self, decoder: .itDecoder) {
                guard var list = vm.activitiesByDay[activity.dayId],
                      let idx = list.firstIndex(where: { $0.id == activity.id }) else { return }
                list[idx] = activity
                list.sort { $0.sortOrder < $1.sortOrder }
                vm.activitiesByDay[activity.dayId] = list
            }

        case .delete(let action):
            if let old = try? action.decodeOldRecord(as: Activity.self, decoder: .itDecoder) {
                vm.activitiesByDay[old.dayId]?.removeAll { $0.id == old.id }
            }
        }
    }

    // MARK: - Days subscription (notes updates, new days)

    private func subscribeDays(tripId: UUID) async {
        let channel = db.client.realtimeV2.channel("trip_days:\(tripId.uuidString)")
        let changes = channel.postgresChange(AnyAction.self, schema: "public", table: "trip_days")

        Task { [weak self] in
            await channel.subscribe()
            for await change in changes {
                guard let self, let vm = self.tripVM else { return }
                switch change {
                case .update(let action):
                    if let day = try? action.decodeRecord(as: TripDay.self, decoder: .itDecoder),
                       let idx = vm.days.firstIndex(where: { $0.id == day.id }) {
                        vm.days[idx] = day
                    }
                case .insert(let action):
                    if let day = try? action.decodeRecord(as: TripDay.self, decoder: .itDecoder),
                       day.tripId == tripId,
                       !vm.days.contains(where: { $0.id == day.id }) {
                        vm.days.append(day)
                        vm.days.sort { $0.dayNumber < $1.dayNumber }
                    }
                case .delete(let action):
                    if let old = try? action.decodeOldRecord(as: TripDay.self, decoder: .itDecoder) {
                        vm.days.removeAll { $0.id == old.id }
                        vm.activitiesByDay.removeValue(forKey: old.id)
                    }
                }
            }
        }
        channels.append(channel)
    }

    // MARK: - Members subscription

    private func subscribeMembers(tripId: UUID) async {
        let channel = db.client.realtimeV2.channel("trip_members:\(tripId.uuidString)")
        let changes = channel.postgresChange(AnyAction.self, schema: "public", table: "trip_members")

        Task { [weak self] in
            await channel.subscribe()
            for await change in changes {
                guard let self else { return }
                switch change {
                case .insert(let action):
                    if let member = try? action.decodeRecord(as: TripMember.self, decoder: .itDecoder),
                       member.tripId == tripId {
                        self.activeMemberIds.insert(member.userId)
                    }
                case .delete(let action):
                    if let old = try? action.decodeOldRecord(as: TripMember.self, decoder: .itDecoder) {
                        self.activeMemberIds.remove(old.userId)
                        self.editingIndicators.removeValue(forKey: old.userId)
                    }
                default: break
                }
            }
        }
        channels.append(channel)
    }
}

// MARK: - JSONDecoder configured for Supabase snake_case + ISO8601 dates

extension JSONDecoder {
    static let itDecoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        d.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let str = try container.decode(String.self)
            // Try ISO8601 with fractional seconds first, then plain
            let isoFull = ISO8601DateFormatter()
            isoFull.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = isoFull.date(from: str) { return date }
            let isoPlain = ISO8601DateFormatter()
            isoPlain.formatOptions = [.withInternetDateTime]
            if let date = isoPlain.date(from: str) { return date }
            // DATE-only columns (e.g. trip start_date)
            let df = DateFormatter()
            df.dateFormat = "yyyy-MM-dd"
            df.timeZone = TimeZone(secondsFromGMT: 0)
            if let date = df.date(from: str) { return date }
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "Cannot decode date: \(str)"
            )
        }
        return d
    }()
}
