import SwiftUI

/// Form for donors to publish surplus food listings.
struct PostDonationView: View {
    @EnvironmentObject private var store: ShareBiteStore
    var onPosted: (() -> Void)?

    @State private var title = ""
    @State private var details = ""
    @State private var category: FoodCategory = .cookedMeals
    @State private var quantityDescription = ""
    @State private var servingsCount = 15
    @State private var donorName = ""
    @State private var donorOrganization = ""
    @State private var pickupLocation = ""
    @State private var pickupWindowStart = Date().addingTimeInterval(1800)
    @State private var pickupWindowEnd = Date().addingTimeInterval(4 * 3600)
    @State private var expiresAt = Date().addingTimeInterval(6 * 3600)
    @State private var selectedTags: Set<DietaryTag> = []
    @State private var notes = ""
    @State private var showConfirmation = false

    private var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !pickupLocation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Food Details") {
                    TextField("Title (e.g., Fresh Bakery Loaves)", text: $title)
                    Picker("Category", selection: $category) {
                        ForEach(FoodCategory.allCases) { item in
                            Label(item.rawValue, systemImage: item.systemImage).tag(item)
                        }
                    }
                    TextField("Quantity (e.g., 2 crates / 10 trays)", text: $quantityDescription)
                    Stepper("Estimated Servings: \(servingsCount)", value: $servingsCount, in: 1...500, step: 5)
                    TextField("Description & Packaging", text: $details, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Dietary & Allergen Tags") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], spacing: 8) {
                        ForEach(DietaryTag.allCases) { tag in
                            let isSelected = selectedTags.contains(tag)
                            Button {
                                if isSelected {
                                    selectedTags.remove(tag)
                                } else {
                                    selectedTags.insert(tag)
                                }
                            } label: {
                                Text(tag.rawValue)
                                    .font(.caption.weight(.medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(isSelected ? Color.accentColor : Color(.tertiarySystemFill))
                                    .foregroundStyle(isSelected ? .white : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Pickup & Expiration") {
                    TextField("Donor Name", text: $donorName)
                    TextField("Organization / Restaurant", text: $donorOrganization)
                    TextField("Pickup Address", text: $pickupLocation)
                    DatePicker("Pickup Starts", selection: $pickupWindowStart, displayedComponents: [.date, .hourAndMinute])
                    DatePicker("Pickup Ends", selection: $pickupWindowEnd, in: pickupWindowStart..., displayedComponents: [.date, .hourAndMinute])
                    DatePicker("Best Before", selection: $expiresAt, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                    TextField("Pickup Instructions (optional)", text: $notes)
                }

                Section {
                    Button {
                        submitDonation()
                    } label: {
                        Label("Publish Food Donation", systemImage: "paperplane.fill")
                            .frame(maxWidth: .infinity)
                            .font(.headline)
                    }
                    .disabled(!canSubmit)
                }
            }
            .navigationTitle("Share Surplus Food")
            .onAppear {
                if donorName.isEmpty { donorName = store.currentUserName }
                if donorOrganization.isEmpty { donorOrganization = store.currentOrganization }
            }
            .alert("Donation Published", isPresented: $showConfirmation) {
                Button("View Explore") {
                    onPosted?()
                }
                Button("Post Another", role: .cancel) {}
            } message: {
                Text("Your surplus food listing is now live for nearby recipients and volunteers.")
            }
        }
    }

    private func submitDonation() {
        store.addDonation(
            title: title,
            details: details,
            category: category,
            quantityDescription: quantityDescription,
            servingsCount: servingsCount,
            donorName: donorName.isEmpty ? store.currentUserName : donorName,
            donorOrganization: donorOrganization.isEmpty ? store.currentOrganization : donorOrganization,
            pickupLocation: pickupLocation,
            pickupWindowStart: pickupWindowStart,
            pickupWindowEnd: pickupWindowEnd,
            expiresAt: expiresAt,
            dietaryTags: Array(selectedTags).sorted { $0.rawValue < $1.rawValue },
            notes: notes
        )

        title = ""
        details = ""
        quantityDescription = ""
        servingsCount = 15
        pickupLocation = ""
        selectedTags = []
        notes = ""
        showConfirmation = true
    }
}
