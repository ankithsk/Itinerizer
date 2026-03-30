// TripDayView.swift
// Itinerizer — Phase 1 + Phase 2
// Scrollable day-by-day itinerary with sticky DayHeaders, activity cards,
// drag-to-reorder, skeleton loading, programmatic scroll-to-today.
// Phase 2: Realtime sync, member avatars, invite sheet.

import SwiftUI

struct TripDayView: View {
    let trip: Trip
    @EnvironmentObject var tripVM: TripViewModel
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var realtimeManager: RealtimeManager

    @State private var showActivitySheet = false
    @State private var selectedDay: TripDay?
    @State private var editingActivity: Activity?
    @State private var scrollToDay: UUID?
    @State private var showInviteSheet = false
    @State private var members: [UserProfile] = []

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.itBackground.ignoresSafeArea()

            if tripVM.isLoadingDays {
                skeletonBody
            } else if tripVM.days.isEmpty {
                EmptyStateView(
                    icon: "calendar.badge.plus",
                    title: "No days yet",
                    message: "Your itinerary days will appear here once the trip is created."
                )
            } else {
                dayScrollView
            }

            // FAB — add activity
            addButton
        }
        .navigationTitle(trip.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar { toolbarContent }
        .task { await tripVM.loadDays(for: trip) }
        .task { await realtimeManager.startListening(to: trip, tripVM: tripVM) }
        .task { await loadMembers() }
        .onDisappear {
            tripVM.clearDays()
            Task { await realtimeManager.stopListening() }
        }
        .sheet(isPresented: $showActivitySheet) {
            if let day = selectedDay {
                ActivityDetailSheet(
                    day: day,
                    editingActivity: editingActivity
                )
                .environmentObject(tripVM)
                .environmentObject(authVM)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
        }
        .onChange(of: showActivitySheet) { _, shown in
            if !shown { editingActivity = nil }
        }
        .sheet(isPresented: $showInviteSheet) {
            InviteSheet(trip: trip)
                .environmentObject(tripVM)
        }
    }

    // MARK: - Day Scroll View

    private var dayScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                // Member avatar strip — always visible at top
                if !members.isEmpty {
                    MemberAvatarRow(
                        members: members,
                        editingIndicators: realtimeManager.editingIndicators
                    )
                    .padding(.horizontal, ITSpacing.xl)
                    .padding(.top, ITSpacing.md)
                    .padding(.bottom, ITSpacing.xs)
                }

                LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                    ForEach(tripVM.days) { day in
                        Section {
                            activitiesSection(for: day)
                        } header: {
                            DayHeader(
                                day: day,
                                weatherTemp: nil,
                                weatherIcon: nil,
                                weatherCondition: nil
                            )
                            .background(Color.itBackground)
                        }
                    }
                    // Bottom padding clears the FAB
                    Color.clear.frame(height: 100)
                }
            }
            .onAppear {
                scrollToToday(proxy: proxy)
            }
            .onChange(of: scrollToDay) { _, id in
                if let id {
                    withAnimation(.itSpring) { proxy.scrollTo(id, anchor: .top) }
                    scrollToDay = nil
                }
            }
        }
    }

    // MARK: - Activities Section

    @ViewBuilder
    private func activitiesSection(for day: TripDay) -> some View {
        let activities = tripVM.activitiesByDay[day.id] ?? []

        VStack(spacing: ITSpacing.cardGap) {
            if activities.isEmpty {
                emptyDayPlaceholder(day: day)
            } else {
                // FIX: onDelete/onMove only work inside List, not VStack/LazyVStack.
                // Use swipe-to-delete via .swipeActions and reorder via EditMode + List
                // embedded inside a styled container that matches the card design.
                List {
                    ForEach(activities) { activity in
                        ActivityCard(activity: activity) {
                            editingActivity = activity
                            selectedDay = day
                            showActivitySheet = true
                        }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                Task { await tripVM.deleteActivity(activity) }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .opacity
                        ))
                    }
                    .onMove { from, to in
                        Task { await tripVM.reorderActivities(dayId: day.id, from: from, to: to) }
                    }
                }
                .listStyle(.plain)
                .scrollDisabled(true)
                // Height: each card ~72pt + cardGap between them
                .frame(height: CGFloat(activities.count) * 84)
                .background(Color.clear)
            }

            // Day notes section
            DayNotesSection(day: day)

            Divider()
                .background(Color.itDivider)
                .padding(.top, ITSpacing.sm)
        }
        .padding(.horizontal, ITSpacing.xl)
        .padding(.vertical, ITSpacing.md)
        .id(day.id)
        .animation(.itSpring, value: activities.count)
    }

    // MARK: - Empty day placeholder

    private func emptyDayPlaceholder(day: TripDay) -> some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            selectedDay = day
            showActivitySheet = true
        }) {
            HStack(spacing: ITSpacing.md) {
                Image(systemName: "plus.circle")
                    .font(.system(size: 20))
                    .foregroundColor(.itAccent.opacity(0.5))
                Text("Add activity")
                    .font(ITFont.body)
                    .foregroundColor(.itSecondaryText)
                Spacer()
            }
            .padding(ITSpacing.cardPad)
            .background(
                RoundedRectangle(cornerRadius: ITRadius.card)
                    .stroke(Color.itDivider, style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
            )
        }
        .buttonStyle(SpringButtonStyle())
    }

    // MARK: - Add FAB

    private var addButton: some View {
        Menu {
            ForEach(tripVM.days) { day in
                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    selectedDay = day
                    showActivitySheet = true
                }) {
                    Label(dayMenuLabel(for: day), systemImage: "calendar")
                }
            }
        } label: {
            ZStack {
                Circle()
                    .fill(Color.itAccent)
                    .frame(width: 56, height: 56)
                    .shadow(color: Color.itAccent.opacity(0.35), radius: 12, x: 0, y: 6)
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white)
            }
        }
        .padding(.trailing, ITSpacing.xl)
        .padding(.bottom, ITSpacing.xl)
        .buttonStyle(SpringButtonStyle())
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showInviteSheet = true
                }) {
                    Label("Invite Friends", systemImage: "person.badge.plus")
                }
                Button(action: { scrollToTodayTapped() }) {
                    Label("Today", systemImage: "calendar.circle")
                }
                EditButton()
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.itAccent)
            }
        }
    }

    // MARK: - Skeleton loading

    private var skeletonBody: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<3, id: \.self) { _ in
                    SkeletonDayHeader()
                    VStack(spacing: ITSpacing.cardGap) {
                        ForEach(0..<2, id: \.self) { _ in
                            SkeletonActivityCard()
                        }
                    }
                    .padding(.horizontal, ITSpacing.xl)
                    .padding(.vertical, ITSpacing.md)
                }
            }
        }
    }

    // MARK: - Helpers

    private func scrollToToday(proxy: ScrollViewProxy) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        if let todayDay = tripVM.days.first(where: {
            cal.startOfDay(for: $0.date) == today
        }) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.itSpring) { proxy.scrollTo(todayDay.id, anchor: .top) }
            }
        }
    }

    private func scrollToTodayTapped() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        if let todayDay = tripVM.days.first(where: {
            cal.startOfDay(for: $0.date) == today
        }) {
            scrollToDay = todayDay.id
        }
    }

    private static let dayMenuFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEE, MMM d"; return f
    }()

    private func dayMenuLabel(for day: TripDay) -> String {
        "Day \(day.dayNumber) — \(TripDayView.dayMenuFormatter.string(from: day.date))"
    }

 