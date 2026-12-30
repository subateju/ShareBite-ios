import SwiftUI

/// Operational hub to track claimed pickups, in-transit deliveries, and completed donations.
struct ActivityHubView: View {
    @EnvironmentObject private var store: ShareBiteStore
    @State private var selectedSegment: ActivitySegment = .active

    enum ActivitySegment: String, CaseIterable, Identifiable {
        case active = "In Progress"
        case completed = "Completed"
        case expired = "Expired"

        var id: String { rawValue }
    }

    private var items: [FoodDonation] {
        switch selectedSegment {
        case .active:
            return store.donations.filter { $0.status == .claimed || $0.status == .inTransit }
        case .completed:
            return store.donations.filter { $0.status == .completed }
        case .expired:
            return store.donations.filter { $0.status == .expired }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Activity Filter", selection: $selectedSegment) {
                    ForEach(ActivitySegment.allCases) { segment in
                        Text(segment.rawValue).tag(segment)
                    }
                }
                .pickerStyle(.segmented)
                .padding()

                if items.isEmpty {
                    Spacer()
                    ContentUnavailableView(
                        "No \(selectedSegment.rawValue) Items",
                        systemImage: "shippingbox",
                        description: Text("Claimed pickups and volunteer deliveries will appear here.")
                    )
                    Spacer()
                } else {
                    List {
                        ForEach(items) { donation in
                            NavigationLink {
                                DonationDetailView(donationID: donation.id)
                            } label: {
                                activityRow(donation)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                if donation.status == .claimed {
                                    Button("In Transit") {
                                        store.markInTransit(id: donation.id)
                                    }
                                    .tint(.orange)
                                }
                                if donation.status == .claimed || donation.status == .inTransit {
                                    Button("Complete") {
                                        store.markCompleted(id: donation.id)
                                    }
                                    .tint(.green)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Activity Hub")
        }
    }

    private func activityRow(_ donation: FoodDonation) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(donation.title)
                    .font(.headline)
                Spacer()
                Label(donation.status.rawValue, systemImage: donation.status.systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(donation.status.tintColor)
            }

            HStack(spacing: 10) {
                Text("\(donation.servingsCount) servings")
                if let claimedBy = donation.claimedBy {
                    Text("• For \(claimedBy)")
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)

            if let volunteer = donation.volunteerName {
                Label("Volunteer: \(volunteer)", systemImage: "car.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
