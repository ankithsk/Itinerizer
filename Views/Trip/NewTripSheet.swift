// NewTripSheet.swift
// Itinerizer — Phase 1
// Half-sheet for creating a new trip: name, destination, date range, emoji + color picker.

import SwiftUI

struct NewTripSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var tripVM: TripViewModel

    @State private var name = ""
    @State private var destination = ""
    @State private var startDate = Date()
    @State private var endDate = Calendar.current.date(byAdding: .day, value: 3, to: Date())!
    @State private var selectedEmoji = "✈️"
    @State private var selectedColor = "2D6BE4"
    @State private var isSaving = false
    @State private var showError = false

    private let emojiOptions = ["✈️","🏖️","🏔️","🌍","🏙️","🎡","🍣","🎭","🚂","🏕️","🌊","🗺️"]
    private let colorOptions = ["2D6BE4","E8A838","34A853","9B59B6","E84393","D93025","1A1A1A","6B6B6B"]

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !destination.trimmingCharacters(in: .whitespaces).isEmpty &&
        startDate <= endDate
    }

    var body: some View {
        NavigationStack {
            ZStack { Color.itBackground.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {

                        // Preview banner
                        tripPreviewBanner
                            .padding(.bottom, ITSpacing.xxl)

                        // Form fields
                        Group {
                            fieldLabel("Trip Name")
                            ITTextField(placeholder: "e.g. Tokyo with the crew", text: $name)
                                .padding(.bottom, ITSpacing.lg)

                            fieldLabel("Destination")
                            ITTextField(placeholder: "City, country or region", text: $destination)
                                .padding(.bottom, ITSpacing.lg)

                            fieldLabel("Dates")
                            dateRangePicker
                                .padding(.bottom, ITSpacing.lg)

                            fieldLabel("Vibe")
                            emojiPicker
                                .padding(.bottom, ITSpacing.md)
                            colorPicker
                        }
                        .padding(.horizontal, ITSpacing.xl)

                        Spacer(minLength: ITSpacing.xxl)
                    }
                }
            }
            .navigationTitle("New Trip")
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
                        Button("Create") { Task { await save() } }
                            .font(ITFont.button)
                            .foregroundColor(isValid ? .itAccent : .itSecondaryText)
                            .disabled(!isValid)
                    }
                }
            }
            .alert("Something went wrong", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(tripVM.errorMessage ?? "Please try again.")
            }
        }
    }

    // MARK: - Sub-views

    private var tripPreviewBanner: some View {
        HStack(spacing: ITSpacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(hex: selectedColor).opacity(0.15))
                    .frame(width: 56, height: 56)
                Text(selectedEmoji).font(.system(size: 28))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(name.isEmpty ? "Trip Name" : name)
                    .font(ITFont.bodySemibold)
                    .foregroundColor(name.isEmpty ? .itSecondaryText : .itPrimaryText)
                    .lineLimit(1)
                Text(destination.isEmpty ? "Destination" : destination)
                    .font(ITFont.caption)
                    .foregroundColor(.itSecondaryText)
                    .lineLimit(1)
                Text(previewDateRange)
                    .font(ITFont.caption)
                    .foregroundColor(.itSecondaryText)
            }
            Spacer()
        }
        .padding(ITSpacing.cardPad)
        .background(Color.itSurface)
        .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
        .itCardShadow()
        .padding(.horizontal, ITSpacing.xl)
        .padding(.top, ITSpacing.lg)
        .animation(.itSpring, value: name)
        .animation(.itSpring, value: destination)
        .animation(.itSpring, value: selectedEmoji)
        .animation(.itSpring, value: selectedColor)
    }

    private var dateRangePicker: some View {
        VStack(spacing: ITSpacing.sm) {
            HStack(spacing: ITSpacing.md) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("FROM").sectionHeaderStyle()
                    DatePicker("", selection: $startDate, displayedComponents: .date)
                        .labelsHidden()
                        .tint(.itAccent)
                        .onChange(of: startDate) { _, new in
                            if endDate < new { endDate = new }
                        }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 4) {
                    Text("TO").sectionHeaderStyle()
                    DatePicker("", selection: $endDate,
                               in: startDate...,
                               displayedComponents: .date)
                        .labelsHidden()
                        .tint(.itAccent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(ITSpacing.cardPad)
            .background(Color.itSurface)
            .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
            .itCardShadow()

            if startDate > endDate {
                Text("End date must be after start date")
                    .font(ITFont.caption)
                    .foregroundColor(.itDestructive)
            }
        }
    }

    private var emojiPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: ITSpacing.sm) {
                ForEach(emojiOptions, id: \.self) { emoji in
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.itSpring) { selectedEmoji = emoji }
                    }) {
                        Text(emoji)
                            .font(.system(size: 24))
                            .frame(width: 48, height: 48)
                            .background(
                                selectedEmoji == emoji
                                    ? Color(hex: selectedColor).opacity(0.15)
                                    : Color.itSurface
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(
                                        selectedEmoji == emoji ? Color(hex: selectedColor) : Color.clear,
                                        lineWidth: 2
                                    )
                            )
                    }
                    .buttonStyle(SpringButtonStyle())
                }
            }
        }
    }

    private var colorPicker: some View {
        HStack(spacing: ITSpacing.sm) {
            ForEach(colorOptions, id: \.self) { hex in
                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.itSpring) { selectedColor = hex }
                }) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: hex))
                            .frame(width: 32, height: 32)
                        if selectedColor == hex {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                }
                .buttonStyle(SpringButtonStyle())
            }
            Spacer()
        }
        .padding(.bottom, ITSpacing.xl)
    }

    // MARK: - Helpers

    @ViewBuilder
    private func fieldLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .sectionHeaderStyle()
            .padding(.bottom, ITSpacing.xs)
    }

    // FIX: static to avoid DateFormatter alloc on every render
    private static let previewFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f
    }()

    private var previewDateRange: String {
        "\(NewTripSheet.previewFormatter.string(from: startDate)) – \(NewTripSheet.previewFormatter.string(from: endDate))"
    }

    // MARK: - Save

    private func save() async {
        guard isValid else { return }
        isSaving = true
        defer { isSaving = false }
        do {
            _ = try await tripVM.createTrip(
                name: name.trimmingCharacters(in: .whitespaces),
                destination: destination.trimmingCharacters(in: .whitespaces),
                startDate: startDate, endDate: endDate,
                coverEmoji: selectedEmoji, coverColor: selectedColor
            )
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            dismiss()
        } catch {
            showError = true
        }
    }
}

// MARK: - ITTextField (shared input style)

struct ITTextField: View {
    let placeholder: String
    @Binding var text: String

    var body: some View {
        TextField(placeholder, text: $text)
            .font(ITFont.body)
            .foregroundColor(.itPrimaryText)
            .padding(.horizontal, ITSpacing.cardPad)
            .padding(.vertical, 14)
            .background(Color.itSurface)
            .clipShape(RoundedRectangle(cornerRadius: ITRadius.input))
            .itCardShadow()
            .tint(.itAccent)
    }
}
