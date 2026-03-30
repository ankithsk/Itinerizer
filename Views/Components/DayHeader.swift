// DayHeader.swift
// Itinerizer
// Sticky day header — day name large, date small, weather chip, divider

import SwiftUI

struct DayHeader: View {
    let day: TripDay
    let weatherTemp: String?
    let weatherIcon: String?
    let weatherCondition: String?
    
    // BUG FIX: static lets — avoid recreating DateFormatters on every render
    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEEE"; return f
    }()
    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMMM d"; return f
    }()

    private var dayName: String { DayHeader.dayFormatter.string(from: day.date) }
    private var dateString: String { DayHeader.dateFormatter.string(from: day.date) }
    
    var body: some View {
        VStack(alignment: .leading, spacing: ITSpacing.xs) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(dayName)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.itPrimaryText)
                    
                    Text(dateString)
                        .font(ITFont.caption)
                        .foregroundColor(.itSecondaryText)
                }
                
                Spacer()
                
                // Weather chip
                if let temp = weatherTemp, let icon = weatherIcon {
                    HStack(spacing: 6) {
                        Image(systemName: icon)
                            .font(.system(size: 14))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundColor(.itAccentAmber)
                        
                        Text(temp)
                            .font(ITFont.caption)
                            .foregroundColor(.itPrimaryText)
                        
                        if let condition = weatherCondition {
                            Text(condition)
                                .font(ITFont.caption)
                                .foregroundColor(.itSecondaryText)
                        }
                    }
                    .padding(.horizontal, ITSpacing.md)
                    .padding(.vertical, ITSpacing.sm)
                    .background(Color.itAccentAmber.opacity(0.08))
                    .clipShape(Capsule())
                }
            }
            
            // Thin divider
            Rectangle()
                .fill(Color.itDivider)
                .frame(height: 0.5)
        }
        .padding(.horizontal, ITSpacing.xl)
        .padding(.top, ITSpacing.sectionTop)
        .padding(.bottom, ITSpacing.md)
        .background(Color.itBackground)
    }
}
