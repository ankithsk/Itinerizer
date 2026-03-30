// DesignSystem.swift
// Itinerizer
// Complete design token system matching the Itinerizer design spec

import SwiftUI

// MARK: - Color Palette

extension Color {
    // Light mode backgrounds
    static let itBackground = Color("Background")
    static let itSurface = Color("Surface")
    static let itDivider = Color("Divider")
    
    // Text
    static let itPrimaryText = Color("PrimaryText")
    static let itSecondaryText = Color("SecondaryText")
    
    // Accent
    static let itAccent = Color(hex: "2D6BE4")
    static let itAccentAmber = Color(hex: "E8A838")
    static let itDestructive = Color(hex: "D93025")
    
    // Activity type colors
    static let itFood = Color(hex: "E8A838")
    static let itTransport = Color(hex: "2D6BE4")
    static let itActivity = Color(hex: "34A853")
    static let itAccommodation = Color(hex: "9B59B6")
    static let itShopping = Color(hex: "E84393")
    
    // Hex initializer
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Typography

struct ITFont {
    /// Screen titles — SF Pro Display, 28pt, semibold
    static let screenTitle = Font.system(size: 28, weight: .semibold, design: .default)
    
    /// Section headers — 13pt, semibold, ALL CAPS, +0.5 tracking
    static let sectionHeader = Font.system(size: 13, weight: .semibold, design: .default)
    
    /// Body / activity titles — 16pt, regular
    static let body = Font.system(size: 16, weight: .regular, design: .default)
    
    /// Body semibold — 16pt, semibold (for card titles)
    static let bodySemibold = Font.system(size: 16, weight: .semibold, design: .default)
    
    /// Captions / timestamps — 13pt, regular
    static let caption = Font.system(size: 13, weight: .regular, design: .default)
    
    /// CTA buttons — 16pt, semibold
    static let button = Font.system(size: 16, weight: .semibold, design: .default)
}


// MARK: - Spacing (8pt base grid)

struct ITSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 28
    
    /// Screen horizontal padding
    static let screenH: CGFloat = 20
    /// Card internal padding
    static let cardPad: CGFloat = 16
    /// Gap between cards
    static let cardGap: CGFloat = 12
    /// Section header top margin
    static let sectionTop: CGFloat = 28
}

// MARK: - Corner Radius

struct ITRadius {
    static let card: CGFloat = 16
    static let button: CGFloat = 14
    static let pill: CGFloat = 999
    static let input: CGFloat = 12
    static let thumbnail: CGFloat = 12
    static let modalSheet: CGFloat = 20
}


// MARK: - Shadow

struct ITShadow: ViewModifier {
    func body(content: Content) -> some View {
        content
            .shadow(color: Color.black.opacity(0.06), radius: 12, x: 0, y: 4)
    }
}

extension View {
    func itCardShadow() -> some View {
        self.modifier(ITShadow())
    }
}

// MARK: - Spring Animation

extension Animation {
    static let itSpring = Animation.spring(response: 0.35, dampingFraction: 0.75)
}

// MARK: - Section Header Modifier

struct SectionHeaderStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(ITFont.sectionHeader)
            .foregroundColor(.itSecondaryText)
            .tracking(0.5)
            .textCase(.uppercase)
    }
}


extension View {
    func sectionHeaderStyle() -> some View {
        self.modifier(SectionHeaderStyle())
    }
}

// MARK: - Activity Type

enum ActivityType: String, Codable, CaseIterable {
    case food
    case transport
    case activity
    case accommodation
    case shopping
    case other
    
    var color: Color {
        switch self {
        case .food: return .itFood
        case .transport: return .itTransport
        case .activity: return .itActivity
        case .accommodation: return .itAccommodation
        case .shopping: return .itShopping
        case .other: return .itAccent
        }
    }
    
    var icon: String {
        switch self {
        case .food: return "fork.knife"
        case .transport: return "car.fill"
        case .activity: return "figure.walk"
        case .accommodation: return "bed.double.fill"
        case .shopping: return "bag.fill"
        case .other: return "mappin"
        }
    }
}
