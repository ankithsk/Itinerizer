// Models.swift
// Itinerizer
// Core data models matching Supabase schema

import Foundation

// MARK: - User Profile

struct UserProfile: Codable, Identifiable, Equatable {
    let id: UUID
    var displayName: String
    var avatarEmoji: String
    var email: String?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case avatarEmoji = "avatar_emoji"
        case email
        case createdAt = "created_at"
    }
}


// MARK: - Trip

struct Trip: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    var destination: String
    var startDate: Date
    var endDate: Date
    var coverEmoji: String
    var coverColor: String
    let createdBy: UUID
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id, name, destination
        case startDate = "start_date"
        case endDate = "end_date"
        case coverEmoji = "cover_emoji"
        case coverColor = "cover_color"
        case createdBy = "created_by"
        case createdAt = "created_at"
    }
}

// MARK: - Trip Member

struct TripMember: Codable, Identifiable, Equatable {
    let id: UUID
    let tripId: UUID
    let userId: UUID
    var role: MemberRole
    let joinedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case tripId = "trip_id"
        case userId = "user_id"
        case role
        case joinedAt = "joined_at"
    }
}


enum MemberRole: String, Codable {
    case creator
    case member
}

// MARK: - Trip Day

struct TripDay: Codable, Identifiable, Equatable {
    let id: UUID
    let tripId: UUID
    var date: Date
    var dayNumber: Int
    var notes: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case tripId = "trip_id"
        case date
        case dayNumber = "day_number"
        case notes
    }
}

// MARK: - Activity

struct Activity: Codable, Identifiable, Equatable {
    let id: UUID
    let dayId: UUID
    var title: String
    var startTime: Date?
    var endTime: Date?
    var location: String?
    var notes: String?
    var linkUrl: String?
    var activityType: ActivityType
    var sortOrder: Int
    var estimatedCost: Double?
    var actualCost: Double?
    let createdBy: UUID
    
    enum CodingKeys: String, CodingKey {
        case id
        case dayId = "day_id"
        case title
        case startTime = "start_time"
        case endTime = "end_time"
        case location, notes
        case linkUrl = "link_url"
        case activityType = "activity_type"
        case sortOrder = "sort_order"
        case estimatedCost = "estimated_cost"
        case actualCost = "actual_cost"
        case createdBy = "created_by"
    }
}

// MARK: - Link Preview

struct LinkPreview: Codable, Identifiable, Equatable {
    let id: UUID
    let url: String
    var title: String?
    var description: String?
    var imageUrl: String?
    var faviconUrl: String?
    var domain: String?
    let fetchedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id, url, title, description
        case imageUrl = "image_url"
        case faviconUrl = "favicon_url"
        case domain
        case fetchedAt = "fetched_at"
    }
}

// MARK: - Packing Item

struct PackingItem: Codable, Identifiable, Equatable {
    let id: UUID
    let tripId: UUID
    var name: String
    var isPacked: Bool
    var assignedTo: UUID?
    var category: String?
    var sortOrder: Int
    
    enum CodingKeys: String, CodingKey {
        case id
        case tripId = "trip_id"
        case name
        case isPacked = "is_packed"
        case assignedTo = "assigned_to"
        case category
        case sortOrder = "sort_order"
    }
}

// MARK: - Outfit Entry

struct OutfitEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let dayId: UUID
    var imageUrl: String?
    var textDescription: String?
    var label: String?
    var sortOrder: Int
    let createdBy: UUID
    
    enum CodingKeys: String, CodingKey {
        case id
        case dayId = "day_id"
        case imageUrl = "image_url"
        case textDescription = "text_description"
        case label
        case sortOrder = "sort_order"
        case createdBy = "created_by"
    }
}
