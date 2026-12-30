import SwiftUI

/// Browse, search, and filter available and active food donations.
struct ExploreDonationsView: View {
    @EnvironmentObject private var store: ShareBiteStore

    @State private var searchText = ""
    @State private var selectedCategory: FoodCategory?
    @State private var selectedDietary: DietaryTag?
    @State private var showAvailableOnly = true

    private var filteredList: [FoodDonation] {
        store.filteredDonations(
            searchText: searchText,
            category: selectedCategory,
            dietaryFilter: selectedDietary,
            statusFilter: showAvailableOnly ? .available : nil
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    filterControls

                    if filteredList.isEmpty {
                        ContentUnavailableView(
                            "No Matching Donations",
                            systemImage: "tray",
                            description: Text("Try adjusting your search or dietary filters, or post new surplus food.")
                        )
                        .padding(.top, 40)
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredList) { donation in
                                NavigationLink {
                                    DonationDetailView(donationID: donation.id)
                                } label: {
                                    DonationCardView(donation: donation)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical, 10)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("ShareBite")
            .searchable(text: $searchText, prompt: "Search food, donors, or locations")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Toggle("Available Only", isOn: $showAvailableOnly)

                        Divider()

                        Picker("Dietary Filter", selection: $selectedDietary) {
                            Text("All Dietary Types").tag(Optional<DietaryTag>.none)
                            ForEach(DietaryTag.allCases) { tag in
                                Text(tag.rawValue).tag(Optional(tag))
                            }
                        }
                    } label: {
                        Label("Filter", systemImage: selectedDietary != nil || !showAvailableOnly ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    }
                }
            }
            .onAppear {
                store.expireOverdueDonations()
            }
        }
    }

    private var filterControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    categoryChip(title: "All", systemImage: "square.grid.2x2.fill", isSelected: selectedCategory == nil) {
                        selectedCategory = nil
                    }
                    ForEach(FoodCategory.allCases) { category in
                        categoryChip(
                            title: category.rawValue,
                            systemImage: category.systemImage,
                            isSelected: selectedCategory == category
                        ) {
                            selectedCategory = (selectedCategory == category) ? nil : category
                        }
                    }
                }
                .padding(.horizontal)
            }

            HStack {
                Text("\(filteredList.count) listing\(filteredList.count == 1 ? "" : "s")")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)

                if let selectedDietary {
                    Text("• \(selectedDietary.rawValue)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                }

                Spacer()

                Toggle("Available only", isOn: $showAvailableOnly)
                    .labelsHidden()
                    .scaleEffect(0.8)
                Text("Available only")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
        }
    }

    private func categoryChip(
        title: String,
        systemImage: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                Text(title)
            }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isSelected ? Color.accentColor : Color(.secondarySystemGroupedBackground))
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(Capsule())
        }
    }
}
