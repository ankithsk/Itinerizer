// ActivityDetailSheet.swift
// Itinerizer — Phase 1
// Add / edit activity half-sheet. Time picker, type selector, location, notes, link.
// Presented at .medium, expands to .large for long notes.

import SwiftUI

struct ActivityDetailSheet: View {
    let day: TripDay
    var editingActivity: Activity?

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var tripVM: TripViewModel
    @EnvironmentObject var authVM: AuthViewModel

    // Form state
    @State private var title = ""
    @State private var activityType: ActivityType = .activity
    @State private var hasStartTime = false
    @State private var startTime = Date()
    @State private var hasEndTime = false
    @State private var endTime = Date()
    @State private var location = ""
    @State private var notes = ""
    @State private var linkUrl = ""
    @State private var estimatedCost = ""

    @State private var isSaving = false
    @State private var showDeleteConfirm = false
    @FocusState private var focusedField: Field?

    private var isEditing: Bool { editingActivity != nil }
    private var isValid: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty }

    private enum Field: Hashable {
        case title, location, notes, link, cost
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack {
                Color.itBackground.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 0) {
                        titleField
                        typePicker
                        timeSection
                        detailSection
                        if isEditing { deleteSection }
                        Color.clear.frame(height: 60)
                    }
                    .padding(.horizontal, ITSpacing.xl)
                    .padding(.top, ITSpacing.md)
                }
            }
            .navigationTitle(isEditing ? "Edit Activity" : "New Activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.itSecondaryText)
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView().tint(.itAccent)
                    } else {
                        Button(isEditing ? "Save" : "Add") {
                            Task { await save() }
                        }
                        .font(ITFont.button)
                        .foregroundColor(isValid ? .itAccent : .itSecondaryText)
                        .disabled(!isValid)
                    }
                }
            }
            .confirmationDialog(
                "Delete this activity?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    Task { await delete() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This cannot be undone.")
            }
        }
        .onAppear { populateIfEditing() }
    }

    // MARK: - Title field

    private var titleField: some View {
        HStack(spacing: ITSpacing.md) {
            // Activity type color indicator dot
            Circle()
                .fill(activityType.color)
                .frame(width: 10, height: 10)

            TextField("Activity name", text: $title)
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.itPrimaryText)
                .focused($focusedField, equals: .title)
                .submitLabel(.done)
        }
        .padding(ITSpacing.cardPad)
        .background(Color.itSurface)
        .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
        .itCardShadow()
        .padding(.bottom, ITSpacing.md)
        .onAppear { focusedField = .title }
    }

    // MARK: - Type picker

    private var typePicker: some View {
        VStack(alignment: .leading, spacing: ITSpacing.sm) {
            Text("TYPE").sectionHeaderStyle()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ITSpacing.sm) {
                    ForEach(ActivityType.allCases, id: \.self) { type in
                        Button(action: {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.itSpring) { activityType = type }
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: type.icon)
                                    .font(.system(size: 12, weight: .medium))
                                Text(type.rawValue.capitalized)
                                    .font(ITFont.caption)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                activityType == type
                                    ? type.color
                                    : Color.itSurface
                            )
                            .foregroundColor(activityType == type ? .white : .itSecondaryText)
                            .clipShape(Capsule())
                            .itCardShadow()
                        }
                        .buttonStyle(SpringButtonStyle())
                    }
                }
            }
        }
        .padding(.bottom, ITSpacing.lg)
    }

    // MARK: - Time section

    private var timeSection: some View {
        VStack(alignment: .leading, spacing: ITSpacing.sm) {
            Text("TIME").sectionHeaderStyle()

            VStack(spacing: 0) {
                timeRow(
                    label: "Start",
                    enabled: $hasStartTime,
                    time: $startTime
                )
                Divider().background(Color.itDivider).padding(.leading, ITSpacing.cardPad)
                timeRow(
                    label: "End",
                    enabled: $hasEndTime,
                    time: $endTime
                )
            }
            .background(Color.itSurface)
            .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
            .itCardShadow()
        }
        .padding(.bottom, ITSpacing.lg)
    }

    private func timeRow(label: String, enabled: Binding<Bool>, time: Binding<Date>) -> some View {
        HStack {
            Toggle(label, isOn: enabled)
                .font(ITFont.body)
                .foregroundColor(.itPrimaryText)
                .tint(.itAccent)

            if enabled.wrappedValue {
                Spacer()
                DatePicker("", selection: time, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .tint(.itAccent)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .padding(.horizontal, ITSpacing.cardPad)
        .padding(.vertical, 14)
        .animation(.itSpring, value: enabled.wrappedValue)
    }

    // MARK: - Detail section (location, notes, link, cost)

    private var detailSection: some View {
        VStack(alignment: .leading, spacing: ITSpacing.sm) {
            Text("DETAILS").sectionHeaderStyle()

            VStack(spacing: 0) {
                detailRow(
                    icon: "mappin", placeholder: "Location",
                    text: $location, field: .location
                )
                Divider().background(Color.itDivider).padding(.leading, 52)

                detailRow(
                    icon: "link", placeholder: "Paste URL (restaurant, maps, video…)",
                    text: $linkUrl, field: .link,
                    keyboardType: .URL,
                    autocapitalization: .never,
                    autocorrect: false
                )

                Divider().background(Color.itDivider).padding(.leading, 52)

                // Notes — multiline
                HStack(alignment: .top, spacing: ITSpacing.md) {
                    Image(systemName: "note.text")
                        .font(.system(size: 16))
                        .foregroundColor(.itSecondaryText)
                        .frame(width: 24)
                        .padding(.top, 3)

                    ZStack(alignment: .topLeading) {
                        if notes.isEmpty {
                            Text("Notes")
                                .font(ITFont.body)
                                .foregroundColor(.itSecondaryText.opacity(0.6))
                                .padding(.top, 1)
                        }
                        TextEditor(text: $notes)
                            .font(ITFont.body)
                            .foregroundColor(.itPrimaryText)
                            .focused($focusedField, equals: .notes)
                            .frame(minHeight: 60)
                            .scrollContentBackground(.hidden)
                    }
                }
                .padding(.horizontal, ITSpacing.cardPad)
                .padding(.vertical, 14)

                Divider().background(Color.itDivider).padding(.leading, 52)

                // Estimated cost
                HStack(spacing: ITSpacing.md) {
                    Image(systemName: "dollarsign")
                        .font(.system(size: 16))
                        .foregroundColor(.itSecondaryText)
                        .frame(width: 24)

                    TextField("Estimated cost", text: $estimatedCost)
                        .font(ITFont.body)
                        .foregroundColor(.itPrimaryText)
                        .focused($focusedField, equals: .cost)
                        .keyboardType(.decimalPad)
                }
                .padding(.horizontal, ITSpacing.cardPad)
                .padding(.vertical, 14)
            }
            .background(Color.itSurface)
            .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
            .itCardShadow()
        }
        .padding(.bottom, ITSpacing.lg)
    }

    // FIX: keyboardType must be applied inside the function directly on TextField,
    // not chained on the some View return — SwiftUI silently drops it otherwise.
    private func detailRow(
        icon: String, placeholder: String,
        text: Binding<String>, field: Field,
        keyboardType: UIKeyboardType = .default,
        autocapitalization: TextInputAutocapitalization = .sentences,
        autocorrect: Bool = true
    ) -> some View {
        HStack(spacing: ITSpacing.md) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(.itSecondaryText)
                .frame(width: 24)
            TextField(placeholder, text: text)
                .font(ITFont.body)
                .foregroundColor(.itPrimaryText)
                .focused($focusedField, equals: field)
                .keyboardType(keyboardType)
                .textInputAutocapitalization(autocapitalization)
                .autocorrectionDisabled(!autocorrect)
        }
        .padding(.horizontal, ITSpacing.cardPad)
        .padding(.vertical, 14)
    }

    // MARK: - Delete section

    private var deleteSection: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            showDeleteConfirm = true
        }) {
            Text("Delete Activity")
                .font(ITFont.body)
                .foregroundColor(.itDestructive)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.itDestructive.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
        }
        .buttonStyle(SpringButtonStyle())
        .padding(.top, ITSpacing.sm)
        .padding(.bottom, ITSpacing.lg)
    }

    // MARK: - Populate (edit mode)

    private func populateIfEditing() {
        guard let a = editingActivity else { return }
        title = a.title
        activityType = a.activityType
        if let t = a.startTime { hasStartTime = true; startTime = t }
        if let t = a.endTime   { hasEndTime = true;   endTime = t }
        location = a.location ?? ""
        notes = a.notes ?? ""
        linkUrl = a.linkUrl ?? ""
        if let cost = a.estimatedCost { estimatedCost = String(cost) }
    }

    // MARK: - Save

    private func save() async {
        guard isValid else { return }
        isSaving = true
        defer { isSaving = false }

        guard let userId = await SupabaseService.shared.currentUserId else { return }

        let existingOrder = tripVM.activitiesByDay[day.id]?.count ?? 0
        let cost = Double(estimatedCost)

        if let existing = editingActivity {
            var updated = existing
            updated.title = title.trimmingCharacters(in: .whitespaces)
            updated.activityType = activityType
            updated.startTime = hasStartTime ? startTime : nil
            updated.endTime = hasEndTime ? endTime : nil
            updated.location = location.isEmpty ? nil : location
            updated.notes = notes.isEmpty ? nil : notes
            updated.linkUrl = linkUrl.isEmpty ? nil : linkUrl
            updated.estimatedCost = cost
            await tripVM.updateActivity(updated)
        } else {
            let new = Activity(
                id: UUID(), dayId: day.id,
                title: title.trimmingCharacters(in: .whitespaces),
                startTime: hasStartTime ? startTime : nil,
                endTime: hasEndTime ? endTime : nil,
                location: location.isEmpty ? nil : location,
                notes: notes.isEmpty ? nil : notes,
                linkUrl: linkUrl.isEmpty ? nil : linkUrl,
                activityType: activityType,
                sortOrder: existingOrder,
                estimatedCost: cost,
                actualCost: nil,
                createdBy: userId
            )
            await tripVM.addActivity(new)
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        dismiss()
    }

    // MARK: - Delete

    private func delete() async {
        guard let activity = editingActivity else { return }
        await tripVM.deleteActivity(activity)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        dismiss()
    }
}
