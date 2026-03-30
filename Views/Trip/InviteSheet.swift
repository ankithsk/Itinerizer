// InviteSheet.swift
// Itinerizer — Phase 2
// Share invite link sheet — shown from TripDayView toolbar.
// Generates link, shows member list, copy + native share actions.

import SwiftUI

struct InviteSheet: View {
    let trip: Trip
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var tripVM: TripViewModel

    @State private var inviteURL: String?
    @State private var isGenerating = false
    @State private var isCopied = false
    @State private var showShareSheet = false
    @State private var members: [UserProfile] = []
    @State private var isLoadingMembers = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.itBackground.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: ITSpacing.xxl) {
                        tripBanner
                        linkSection
                        membersSection
                        Spacer(minLength: ITSpacing.xxl)
                    }
                    .padding(.horizontal, ITSpacing.xl)
                    .padding(.top, ITSpacing.lg)
                }
            }
            .navigationTitle("Invite Friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.itAccent)
                }
            }
        }
        .task {
            await generateLink()
            await loadMembers()
        }
        .sheet(isPresented: $showShareSheet) {
            if let url = inviteURL {
                ShareSheet(items: [url])
            }
        }
    }

    // MARK: - Sub-views

    private var tripBanner: some View {
        HStack(spacing: ITSpacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(hex: trip.coverColor).opacity(0.15))
                    .frame(width: 48, height: 48)
                Text(trip.coverEmoji).font(.system(size: 24))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(trip.name)
                    .font(ITFont.bodySemibold)
                    .foregroundColor(.itPrimaryText)
                Text(trip.destination)
                    .font(ITFont.caption)
                    .foregroundColor(.itSecondaryText)
            }
            Spacer()
        }
        .padding(ITSpacing.cardPad)
        .background(Color.itSurface)
        .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
        .itCardShadow()
    }

    private var linkSection: some View {
        VStack(alignment: .leading, spacing: ITSpacing.sm) {
            Text("INVITE LINK").sectionHeaderStyle()

            if isGenerating {
                HStack {
                    ProgressView().tint(.itAccent)
                    Text("Generating link…")
                        .font(ITFont.caption)
                        .foregroundColor(.itSecondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ITSpacing.cardPad)
                .background(Color.itSurface)
                .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
                .itCardShadow()

            } else if let url = inviteURL {
                // Link display
                HStack(spacing: ITSpacing.sm) {
                    Image(systemName: "link")
                        .font(.system(size: 14))
                        .foregroundColor(.itAccent)

                    Text(url)
                        .font(ITFont.caption)
                        .foregroundColor(.itSecondaryText)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(ITSpacing.cardPad)
                .background(Color.itSurface)
                .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
                .itCardShadow()

                // Action buttons
                HStack(spacing: ITSpacing.sm) {
                    // Copy
                    Button(action: copyLink) {
                        HStack(spacing: 6) {
                            Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                                .font(.system(size: 14, weight: .medium))
                            Text(isCopied ? "Copied!" : "Copy Link")
                                .font(ITFont.caption)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(isCopied ? Color.itActivity.opacity(0.12) : Color.itSurface)
                        .foregroundColor(isCopied ? Color.itActivity : .itPrimaryText)
                        .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
                        .itCardShadow()
                    }
                    .buttonStyle(SpringButtonStyle())

                    // Share
                    Button(action: { showShareSheet = true }) {
                        HStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 14, weight: .medium))
                            Text("Share")
                                .font(ITFont.caption)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.itAccent)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
                    }
                    .buttonStyle(SpringButtonStyle())
                }
            }

            if let err = errorMessage {
                Text(err)
                    .font(ITFont.caption)
                    .foregroundColor(.itDestructive)
            }

            Text("Link expires in 7 days · Anyone with the link can join")
                .font(.system(size: 11))
                .foregroundColor(.itSecondaryText.opacity(0.6))
        }
    }

    private var membersSection: some View {
        VStack(alignment: .leading, spacing: ITSpacing.sm) {
            HStack {
                Text("MEMBERS").sectionHeaderStyle()
                Spacer()
                Text("\(members.count)")
                    .font(ITFont.caption)
                    .foregroundColor(.itSecondaryText)
            }

            if isLoadingMembers {
                ForEach(0..<2, id: \.self) { _ in
                    HStack(spacing: ITSpacing.md) {
                        Circle().fill(Color.itDivider).frame(width: 40, height: 40)
                        VStack(alignment: .leading, spacing: 4) {
                            RoundedRectangle(cornerRadius: 4).fill(Color.itDivider)
                                .frame(width: 120, height: 14)
                            RoundedRectangle(cornerRadius: 4).fill(Color.itDivider)
                                .frame(width: 80, height: 11)
                        }
                        Spacer()
                    }
                    .padding(ITSpacing.cardPad)
                    .background(Color.itSurface)
                    .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
                    .shimmer()
                }
            } else {
                ForEach(members) { member in
                    memberRow(member)
                }
            }
        }
    }

    private func memberRow(_ member: UserProfile) -> some View {
        HStack(spacing: ITSpacing.md) {
            Text(member.avatarEmoji)
                .font(.system(size: 22))
                .frame(width: 40, height: 40)
                .background(Color.itAccent.opacity(0.08))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(member.displayName)
                    .font(ITFont.body)
                    .foregroundColor(.itPrimaryText)
                if let email = member.email {
                    Text(email)
                        .font(ITFont.caption)
                        .foregroundColor(.itSecondaryText)
                        .lineLimit(1)
                }
            }

            Spacer()

            // Creator badge
            if member.id == trip.createdBy {
                Text("Creator")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.itAccent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.itAccent.opacity(0.1))
                    .clipShape(Capsule())
            }
        }
        .padding(ITSpacing.cardPad)
        .background(Color.itSurface)
        .clipShape(RoundedRectangle(cornerRadius: ITRadius.card))
        .itCardShadow()
    }

    // MARK: - Actions

    private func generateLink() async {
        isGenerating = true
        do {
            inviteURL = try await InviteService.shared.createInviteLink(for: trip)
        } catch {
            errorMessage = "Couldn't create invite link."
        }
        isGenerating = false
    }

    private func loadMembers() async {
        isLoadingMembers = true
        do {
            let memberships: [TripMember] = try await SupabaseService.shared.fetch(
                from: "trip_members",
                filters: ["trip_id": trip.id.uuidString.lowercased()]
            )
            let userIds = memberships.map { $0.userId.uuidString.lowercased() }
            members = try await SupabaseService.shared.fetchIn(
                from: "profiles", column: "id", values: userIds
            )
        } catch {
            // Non-fatal — just show empty list
        }
        isLoadingMembers = false
    }

    private func copyLink() {
        guard let url = inviteURL else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        UIPasteboard.general.string = url
        withAnimation(.itSpring) { isCopied = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation(.itSpring) { isCopied = false }
        }
    }
}

// MARK: - UIActivityViewController wrapper

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uvc: UIActivityViewController, context: Context) {}
}
