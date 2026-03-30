// DayNotesSection.swift
// Itinerizer — Phase 1
// Collapsible freeform notes per day. Auto-saves with 1.5s debounce.
// FIX: Reads live notes from tripVM.days so the header badge reflects
// notes saved by other group members in real time, not just the initial value.

import SwiftUI
import Combine

struct DayNotesSection: View {
    let day: TripDay
    @EnvironmentObject var tripVM: TripViewModel

    @State private var isExpanded = false
    @State private var draftNotes = ""
    @State private var isSaving = false
    @FocusState private var isFocused: Bool
    @State private var saveCancellable: AnyCancellable?

    // FIX: always read live copy from the VM so badge updates when VM changes
    private var liveDay: TripDay {
        tripVM.days.first(where: { $0.id == day.id }) ?? day
    }
    private var hasNotes: Bool { !(liveDay.notes?.isEmpty ?? true) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header toggle
            Button(action: {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(.itSpring) { isExpanded.toggle() }
                // Sync draft from live source on first open
                if isExpanded && draftNotes.isEmpty {
                    draftNotes = liveDay.notes ?? ""
                }
            }) {
                HStack(spacing: ITSpacing.sm) {
                    Image(systemName: hasNotes ? "note.text" : "note.text.badge.plus")
                        .font(.system(size: 13))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundColor(hasNotes ? .itAccent : .itSecondaryText.opacity(0.5))

                    Text(hasNotes ? "Day Notes" : "Add day notes")
                        .font(ITFont.caption)
                        .foregroundColor(hasNotes ? .itPrimaryText : .itSecondaryText)

                    Spacer()

                    if isSaving {
                        ProgressView().scaleEffect(0.7).tint(.itSecondaryText)
                    } else {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.itSecondaryText.opacity(0.5))
                    }
                }
                .padding(.vertical, ITSpacing.sm)
            }
            .buttonStyle(SpringButtonStyle())

            if isExpanded {
                ZStack(alignment: .topLeading) {
                    if draftNotes.isEmpty {
                        Text("Notes, reminders, things to watch out for…")
                            .font(ITFont.caption)
                            .foregroundColor(.itSecondaryText.opacity(0.5))
                            .padding(.top, 8)
                            .padding(.leading, 4)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $draftNotes)
                        .font(ITFont.caption)
                        .foregroundColor(.itPrimaryText)
                        .focused($isFocused)
                        .frame(minHeight: 80)
                        .scrollContentBackground(.hidden)
                        .onChange(of: draftNotes) { _, newValue in
                            scheduleSave(text: newValue)
                        }
                        .onDisappear {
                            saveCancellable?.cancel()
                            // FIX: compare against liveDay, not the stale `day`
                            if draftNotes != (liveDay.notes ?? "") {
                                Task { await saveNow() }
                            }
                        }
                }
                .padding(.horizontal, 4)
                .padding(.bottom, ITSpacing.sm)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, ITSpacing.cardPad)
        .padding(.vertical, ITSpacing.sm)
        .background(Color.itSurface.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
        // FIX: seed draftNotes from liveDay, not the prop that never updates
        .onAppear { draftNotes = liveDay.notes ?? "" }
    }

    // MARK: - Save helpers

    private func scheduleSave(text: String) {
        saveCancellable?.cancel()
        saveCancellable = Just(text)
            .delay(for: .seconds(1.5), scheduler: RunLoop.main)
            .sink { _ in Task { await saveNow() } }
    }

    private func saveNow() async {
        guard draftNotes != (liveDay.notes ?? "") else { return }
        isSaving = true
        await tripVM.updateDayNotes(liveDay, notes: draftNotes)
        isSaving = false
    }
}
