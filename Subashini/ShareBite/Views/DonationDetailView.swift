import SwiftUI

/// Detailed view for a food donation with lifecycle actions for donors, recipients, and volunteers.
struct DonationDetailView: View {
    @EnvironmentObject private var store: ShareBiteStore
    @Environment(\.dismiss) private var dismiss

    let donationID: UUID

    @State private var showClaimAlert = false
    @State private var customClaimerName = ""
    @State private var showVolunteerAlert = false
    @State private var customVolunteerName = ""
    @State private var showDeleteConfirm = false

    private var donation: FoodDonation? {
        store.donations.first { $0.id == donationID }
    }

    var body: some View {
        Group {
            if let donation {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        headerSection(donation)
                        logisticsSection(donation)
                        dietarySection(donation)
                        workflowStatusSection(donation)
                        actionButtons(donation)
                    }
                    .padding()
                }
                .background(Color(.systemGroupedBackground))
                .navigationTitle("Donation Details")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
                .alert("Claim Food Donation", isPresented: $showClaimAlert) {
                    TextField("Recipient / Organization Name", text: $customClaimerName)
                    Button("Confirm Claim") {
                        let name = customClaimerName.trimmingCharacters(in: .whitespacesAndNewlines)
                        store.claimDonation(
                            id: donation.id,
                            recipientName: name.isEmpty ? store.currentOrganization : name
                        )
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("Enter the recipient or organization picking up these \(donation.servingsCount) servings.")
                }
                .alert("Assign Volunteer Driver", isPresented: $showVolunteerAlert) {
                    TextField("Volunteer Name", text: $customVolunteerName)
                    Button("Start Delivery") {
                        let name = customVolunteerName.trimmingCharacters(in: .whitespacesAndNewlines)
                        store.markInTransit(
                            id: donation.id,
                            volunteerName: name.isEmpty ? store.currentUserName : name
                        )
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("Confirm the volunteer handling pickup and delivery.")
                }
                .confirmationDialog(
                    "Delete this listing?",
                    isPresented: $showDeleteConfirm,
                    titleVisibility: .visible
                ) {
                    Button("Delete Listing", role: .destructive) {
                        store.deleteDonation(id: donation.id)
                        dismiss()
                    }
                    Button("Cancel", role: .cancel) {}
                }
            } else {
                ContentUnavailableView(
                    "Listing Unavailable",
                    systemImage: "tray",
                    description: Text("This food donation was removed.")
                )
            }
        }
    }

    private func headerSection(_ donation: FoodDonation) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(donation.category.tintColor.opacity(0.15))
                        .frame(width: 52, height: 52)
                    Image(systemName: donation.category.systemImage)
                        .font(.title2)
                        .foregroundStyle(donation.category.tintColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(donation.category.rawValue)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(donation.category.tintColor)
                    Text(donation.title)
                        .font(.title3.bold())
                }
            }

            if !donation.details.isEmpty {
                Text(donation.details)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                Label("\(donation.servingsCount) servings", systemImage: "person.2.fill")
                if !donation.quantityDescription.isEmpty {
                    Text("• \(donation.quantityDescription)")
                }
            }
            .font(.subheadline.weight(.medium))
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func logisticsSection(_ donation: FoodDonation) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pickup & Safety")
                .font(.headline)

            LabeledContent("Donor", value: "\(donation.donorName) (\(donation.donorOrganization))")
            LabeledContent("Location", value: donation.pickupLocation)
            LabeledContent(
                "Pickup Window",
                value: "\(donation.pickupWindowStart.formatted(date: .omitted, time: .shortened)) – \(donation.pickupWindowEnd.formatted(date: .omitted, time: .shortened))"
            )
            LabeledContent(
                "Best Before",
                value: "\(donation.expiresAt.formatted(date: .abbreviated, time: .shortened)) (\(donation.timeRemainingText()))"
            )

            if !donation.notes.isEmpty {
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Handling Notes")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(donation.notes)
                        .font(.subheadline)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private func dietarySection(_ donation: FoodDonation) -> some View {
        if !donation.dietaryTags.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Dietary & Allergen Info")
                    .font(.headline)

                FlowLayout(spacing: 8) {
                    ForEach(donation.dietaryTags) { tag in
                        Text(tag.rawValue)
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.accentColor.opacity(0.12))
                            .foregroundStyle(Color.accentColor)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func workflowStatusSection(_ donation: FoodDonation) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Donation Status")
                    .font(.headline)
                Spacer()
                Label(donation.status.rawValue, systemImage: donation.status.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(donation.status.tintColor)
            }

            if let claimedBy = donation.claimedBy {
                LabeledContent("Claimed By", value: claimedBy)
            }
            if let volunteer = donation.volunteerName {
                LabeledContent("Volunteer", value: volunteer)
            }
            if let completedAt = donation.completedAt {
                LabeledContent("Completed", value: completedAt.formatted(date: .abbreviated, time: .shortened))
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private func actionButtons(_ donation: FoodDonation) -> some View {
        VStack(spacing: 10) {
            switch donation.status {
            case .available:
                Button {
                    customClaimerName = store.currentOrganization
                    showClaimAlert = true
                } label: {
                    Label("Claim This Donation", systemImage: "hand.raised.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

            case .claimed:
                Button {
                    customVolunteerName = store.currentUserName
                    showVolunteerAlert = true
                } label: {
                    Label("Start Volunteer Pickup (In Transit)", systemImage: "box.truck.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button {
                    store.markCompleted(id: donation.id)
                } label: {
                    Label("Mark Picked Up & Completed", systemImage: "checkmark.seal.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button(role: .destructive) {
                    store.cancelClaim(id: donation.id)
                } label: {
                    Text("Release Claim")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderless)

            case .inTransit:
                Button {
                    store.markCompleted(id: donation.id)
                } label: {
                    Label("Confirm Delivery Completed", systemImage: "checkmark.seal.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button(role: .destructive) {
                    store.cancelClaim(id: donation.id)
                } label: {
                    Text("Cancel Delivery & Re-list")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderless)

            case .completed, .expired:
                EmptyView()
            }
        }
        .padding(.top, 4)
    }
}

/// Simple wrapping layout for dietary tag pills.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 300
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
