// SupabaseService.swift
// Itinerizer
// Singleton networking layer wrapping supabase-swift SDK

import Foundation
import Supabase

@MainActor
final class SupabaseService: ObservableObject {
    
    static let shared = SupabaseService()
    
    let client: SupabaseClient
    
    private init() {
        client = SupabaseClient(
            supabaseURL: SupabaseConfig.projectURL,
            supabaseKey: SupabaseConfig.anonKey
        )
    }
    
    // MARK: - Auth Helpers
    
    var currentSession: Session? {
        get async {
            try? await client.auth.session
        }
    }
    
    var currentUserId: UUID? {
        get async {
            await currentSession?.user.id
        }
    }
    
    // MARK: - Generic CRUD
    
    /// Fetch all rows from a table with optional filters
    func fetch<T: Decodable>(
        from table: String,
        filters: [String: String] = [:],
        orderBy: String? = nil,
        ascending: Bool = true
    ) async throws -> [T] {
        var query = client.from(table).select()
        
        for (key, value) in filters {
            query = query.eq(key, value: value)
        }
        
        if let orderBy {
            query = query.order(orderBy, ascending: ascending)
        }
        
        return try await query.execute().value
    }
    
    /// Insert a single row
    func insert<T: Encodable>(
        into table: String,
        values: T
    ) async throws {
        try await client.from(table)
            .insert(values)
            .execute()
    }
    
    /// Insert and return the inserted row
    func insertAndReturn<T: Codable>(
        into table: String,
        values: T
    ) async throws -> T {
        try await client.from(table)
            .insert(values)
            .select()
            .single()
            .execute()
            .value
    }
    
    /// Update rows matching a filter
    func update<T: Encodable>(
        table: String,
        values: T,
        matchColumn: String,
        matchValue: String
    ) async throws {
        try await client.from(table)
            .update(values)
            .eq(matchColumn, value: matchValue)
            .execute()
    }
    
    /// Delete rows matching a filter
    func delete(
        from table: String,
        matchColumn: String,
        matchValue: String
    ) async throws {
        try await client.from(table)
            .delete()
            .eq(matchColumn, value: matchValue)
            .execute()
    }
    
    /// Fetch a single row by ID
    func fetchById<T: Decodable>(
        from table: String,
        id: UUID
    ) async throws -> T {
        try await client.from(table)
            .select()
            .eq("id", value: id.uuidString)
            .single()
            .execute()
            .value
    }
    
    /// Fetch rows where a column matches any value in a list (SQL IN clause)
    /// BUG FIX: Replaces N+1 loop pattern — fetches all matching rows in one query
    func fetchIn<T: Decodable>(
        from table: String,
        column: String,
        values: [String],
        orderBy: String? = nil,
        ascending: Bool = true
    ) async throws -> [T] {
        guard !values.isEmpty else { return [] }
        var query = client.from(table).select().in(column, values: values)
        if let orderBy {
            query = query.order(orderBy, ascending: ascending)
        }
        return try await query.execute().value
    }
    
    /// Subscribe to changes on a table, filtered by a column
    func subscribe(
        to table: String,
        filterColumn: String? = nil,
        filterValue: String? = nil,
        onChange: @escaping (AnyAction) -> Void
    ) -> RealtimeChannelV2 {
        let channel = client.realtimeV2.channel("public:\(table)")
        
        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table: table
        )
        
        Task {
            await channel.subscribe()
            for await change in changes {
                onChange(change)
            }
        }
        
        return channel
    }
    
    /// Unsubscribe from a channel
    func unsubscribe(_ channel: RealtimeChannelV2) async {
        await client.realtimeV2.removeChannel(channel)
    }
}
