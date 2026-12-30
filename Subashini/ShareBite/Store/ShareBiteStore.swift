import Foundation
import Combine

/// Persists and manages food donations, claims, volunteer deliveries, and impact metrics.
@MainActor
final class ShareBiteStore: ObservableObject {
    @Published private(set) var donations: [FoodDonation] = []
    @Published var currentRole: UserRole = .recipient
    @Published var currentUserName: String = "Subashini"
    @Published var currentOrganization: String = "Community Hope Kitchen"

    private let storageURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(storageURL: URL? = nil, seedIfEmpty: Bool = true) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.storageURL = docs.appendingPathComponent("sharebite_donations.json")
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder

        load(seedIfEmpty: seedIfEmpty)
    }

    // MARK: - Persistence

    func load(seedIfEmpty: Bool = true) {
        guard FileManager.default.fileExists(atPath: storageURL.path),
              let data = try? Data(contentsOf: storageURL),
              let decoded = try? decoder.decode([FoodDonation].self, from: data) else {
            if seedIfEmpty {
                donations = Self.makeSampleDonations()
                save()
            } else {
                donations = []
            }
            return
        }
        donations = decoded
        expireOverdueDonations()
    }

    private func save() {
        do {
            let data = try encoder.encode(donations)
            try data.write(to: storageURL, options: [.atomic])
        } catch {
            // Keep in-memory state intact even if disk write fails in restricted environments.
        }
    }

    func resetSampleData() {
        donations = Self.makeSampleDonations()
        save()
    }

    // MARK: - CRUD & Workflow Actions

    @discardableResult
    func addDonation(
        title: String,
        details: String,
        category: FoodCategory,
        quantityDescription: String,
        servingsCount: Int,
        donorName: String,
        donorOrganization: String,
        pickupLocation: String,
        pickupWindowStart: Date,
        pickupWindowEnd: Date,
        expiresAt: Date,
        dietaryTags: [DietaryTag],
        notes: String = ""
    ) -> FoodDonation {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let donation = FoodDonation(
            title: trimmedTitle.isEmpty ? "Surplus Food" : trimmedTitle,
            details: details.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            quantityDescription: quantityDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            servingsCount: max(1, servingsCount),
            donorName: donorName.trimmingCharacters(in: .whitespacesAndNewlines),
            donorOrganization: donorOrganization.trimmingCharacters(in: .whitespacesAndNewlines),
            pickupLocation: pickupLocation.trimmingCharacters(in: .whitespacesAndNewlines),
            pickupWindowStart: pickupWindowStart,
            pickupWindowEnd: max(pickupWindowStart, pickupWindowEnd),
            expiresAt: expiresAt,
            dietaryTags: dietaryTags,
            status: .available,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        donations.insert(donation, at: 0)
        save()
        return donation
    }

    func deleteDonation(id: UUID) {
        donations.removeAll { $0.id == id }
        save()
    }

    @discardableResult
    func claimDonation(id: UUID, recipientName: String? = nil) -> Bool {
        guard let index = donations.firstIndex(where: { $0.id == id }),
              donations[index].status == .available,
              !donations[index].isPastExpiration() else {
            return false
        }
        let claimer = (recipientName ?? currentUserName).trimmingCharacters(in: .whitespacesAndNewlines)
        donations[index].status = .claimed
        donations[index].claimedBy = claimer.isEmpty ? "Community Member" : claimer
        save()
        return true
    }

    @discardableResult
    func assignVolunteer(id: UUID, volunteerName: String? = nil) -> Bool {
        guard let index = donations.firstIndex(where: { $0.id == id }),
              donations[index].status == .claimed || donations[index].status == .inTransit else {
            return false
        }
        let driver = (volunteerName ?? currentUserName).trimmingCharacters(in: .whitespacesAndNewlines)
        donations[index].volunteerName = driver.isEmpty ? "Volunteer Driver" : driver
        save()
        return true
    }

    @discardableResult
    func markInTransit(id: UUID, volunteerName: String? = nil) -> Bool {
        guard let index = donations.firstIndex(where: { $0.id == id }),
              donations[index].status == .claimed else {
            return false
        }
        donations[index].status = .inTransit
        if let volunteerName, !volunteerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            donations[index].volunteerName = volunteerName.trimmingCharacters(in: .whitespacesAndNewlines)
        } else if donations[index].volunteerName == nil {
            donations[index].volunteerName = currentUserName
        }
        save()
        return true
    }

    @discardableResult
    func markCompleted(id: UUID, completedAt: Date = Date()) -> Bool {
        guard let index = donations.firstIndex(where: { $0.id == id }),
              donations[index].status == .claimed || donations[index].status == .inTransit else {
            return false
        }
        donations[index].status = .completed
        donations[index].completedAt = completedAt
        save()
        return true
    }

    @discardableResult
    func cancelClaim(id: UUID) -> Bool {
        guard let index = donations.firstIndex(where: { $0.id == id }),
              donations[index].status == .claimed || donations[index].status == .inTransit else {
            return false
        }
        donations[index].status = donations[index].isPastExpiration() ? .expired : .available
        donations[index].claimedBy = nil
        donations[index].volunteerName = nil
        save()
        return true
    }

    /// Transitions any available or claimed donations past their expiration time to `.expired`.
    func expireOverdueDonations(now: Date = Date()) {
        var didChange = false
        for index in donations.indices {
            if (donations[index].status == .available || donations[index].status == .claimed),
               donations[index].isPastExpiration(relativeTo: now) {
                donations[index].status = .expired
                didChange = true
            }
        }
        if didChange {
            save()
        }
    }

    // MARK: - Queries & Impact

    func filteredDonations(
        searchText: String = "",
        category: FoodCategory? = nil,
        dietaryFilter: DietaryTag? = nil,
        statusFilter: DonationStatus? = nil
    ) -> [FoodDonation] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return donations.filter { item in
            if let statusFilter, item.status != statusFilter {
                return false
            }
            if let category, item.category != category {
                return false
            }
            if let dietaryFilter, !item.dietaryTags.contains(dietaryFilter) {
                return false
            }
            if !query.isEmpty {
                let haystack = [
                    item.title,
                    item.details,
                    item.donorOrganization,
                    item.donorName,
                    item.pickupLocation,
                    item.category.rawValue
                ].joined(separator: " ").lowercased()
                if !haystack.contains(query) {
                    return false
                }
            }
            return true
        }
        .sorted { lhs, rhs in
            // Surface urgent available items first, then newest.
            if lhs.status != rhs.status {
                if lhs.status == .available { return true }
                if rhs.status == .available { return false }
            }
            return lhs.expiresAt < rhs.expiresAt
        }
    }

    var impactSummary: ImpactSummary {
        let completed = donations.filter { $0.status == .completed }
        let totalMeals = completed.reduce(0) { $0 + $1.servingsCount }
        let activeCount = donations.filter { $0.status == .available || $0.status == .claimed }.count
        let transitCount = donations.filter { $0.status == .inTransit }.count
        // Standard food rescue estimate: ~0.45 kg per meal, ~2.5 kg CO2e avoided per kg food rescued.
        let kgRescued = Double(totalMeals) * 0.45
        let co2Saved = kgRescued * 2.5

        return ImpactSummary(
            totalMealsShared: totalMeals,
            completedDonationsCount: completed.count,
            activeListingsCount: activeCount,
            inTransitCount: transitCount,
            estimatedKgRescued: kgRescued,
            estimatedCO2SavedKg: co2Saved
        )
    }

    func servingsByCategory() -> [(category: FoodCategory, servings: Int)] {
        FoodCategory.allCases.map { category in
            let sum = donations
                .filter { $0.category == category && $0.status != .expired }
                .reduce(0) { $0 + $1.servingsCount }
            return (category, sum)
        }
        .filter { $0.servings > 0 }
        .sorted { $0.servings > $1.servings }
    }

    // MARK: - Sample Data

    static func makeSampleDonations(now: Date = Date()) -> [FoodDonation] {
        [
            FoodDonation(
                title: "Artisan Sourdough & Croissants",
                details: "Freshly baked morning loaves, baguettes, and butter croissants packaged in paper bags.",
                category: .bakery,
                quantityDescription: "3 large crates (approx. 12 kg)",
                servingsCount: 35,
                donorName: "Elena Vance",
                donorOrganization: "Hearth & Crumb Bakery",
                pickupLocation: "42 Market Street, Downtown",
                pickupWindowStart: now.addingTimeInterval(1800),
                pickupWindowEnd: now.addingTimeInterval(3 * 3600),
                expiresAt: now.addingTimeInterval(3.5 * 3600),
                dietaryTags: [.vegetarian],
                status: .available,
                notes: "Ring back alley bell for kitchen pickup."
            ),
            FoodDonation(
                title: "Organic Farm Vegetable Boxes",
                details: "Surplus heirloom tomatoes, kale, carrots, and bell peppers from weekend harvest.",
                category: .produce,
                quantityDescription: "6 wooden crates",
                servingsCount: 50,
                donorName: "Marcus Green",
                donorOrganization: "GreenValley Co-op",
                pickupLocation: "118 Oak Avenue, Westside",
                pickupWindowStart: now.addingTimeInterval(3600),
                pickupWindowEnd: now.addingTimeInterval(6 * 3600),
                expiresAt: now.addingTimeInterval(18 * 3600),
                dietaryTags: [.vegan, .vegetarian, .glutenFree, .nutFree, .dairyFree],
                status: .available,
                notes: "Refrigerated storage until 6 PM."
            ),
            FoodDonation(
                title: "Mediterranean Chickpea & Rice Bowls",
                details: "Individually sealed hot meal containers with roasted vegetables and tahini dressing.",
                category: .cookedMeals,
                quantityDescription: "24 sealed meal trays",
                servingsCount: 24,
                donorName: "Tariq Al-Mansoor",
                donorOrganization: "Olive & Cedar Bistro",
                pickupLocation: "705 Elm Boulevard, Midtown",
                pickupWindowStart: now.addingTimeInterval(900),
                pickupWindowEnd: now.addingTimeInterval(2.5 * 3600),
                expiresAt: now.addingTimeInterval(3 * 3600),
                dietaryTags: [.vegan, .halal, .glutenFree, .dairyFree],
                status: .claimed,
                claimedBy: "St. Jude Youth Shelter",
                volunteerName: "Priya Nair",
                notes: "Keep upright during transport."
            ),
            FoodDonation(
                title: "Greek Yogurt & Almond Milk Cartons",
                details: "Unopened retail packs approaching sell-by date, stored at 3°C.",
                category: .dairy,
                quantityDescription: "40 cartons & tubs",
                servingsCount: 40,
                donorName: "Hannah Lee",
                donorOrganization: "FreshMart Neighborhood Grocer",
                pickupLocation: "89 Pine Road, Northgate",
                pickupWindowStart: now.addingTimeInterval(1200),
                pickupWindowEnd: now.addingTimeInterval(4 * 3600),
                expiresAt: now.addingTimeInterval(8 * 3600),
                dietaryTags: [.vegetarian, .glutenFree],
                status: .inTransit,
                claimedBy: "Sunrise Senior Center",
                volunteerName: "David Kim",
                notes: "Insulated cooler bags provided."
            ),
            FoodDonation(
                title: "Whole Grain Pasta & Lentil Cans",
                details: "Shelf-stable pantry staples from community food drive.",
                category: .pantry,
                quantityDescription: "150 assorted dry & canned goods",
                servingsCount: 120,
                donorName: "Subashini",
                donorOrganization: "City Tech Volunteers",
                pickupLocation: "210 Civic Plaza, Suite B",
                pickupWindowStart: now.addingTimeInterval(-48 * 3600),
                pickupWindowEnd: now.addingTimeInterval(-44 * 3600),
                expiresAt: now.addingTimeInterval(720 * 3600),
                dietaryTags: [.vegan, .vegetarian, .nutFree, .dairyFree],
                status: .completed,
                claimedBy: "Harbor Food Bank",
                volunteerName: "Samira Patel",
                createdAt: now.addingTimeInterval(-50 * 3600),
                completedAt: now.addingTimeInterval(-43 * 3600),
                notes: "Delivered to main warehouse."
            ),
            FoodDonation(
                title: "Prepared Vegetable Curry & Naan",
                details: "Catering surplus from university symposium, packed in food-grade chafing pans.",
                category: .cookedMeals,
                quantityDescription: "4 large catering trays",
                servingsCount: 60,
                donorName: "Arjun Rao",
                donorOrganization: "Campus Dining Services",
                pickupLocation: "University Student Union, Loading Dock 2",
                pickupWindowStart: now.addingTimeInterval(-24 * 3600),
                pickupWindowEnd: now.addingTimeInterval(-20 * 3600),
                expiresAt: now.addingTimeInterval(-16 * 3600),
                dietaryTags: [.vegetarian, .halal, .nutFree],
                status: .completed,
                claimedBy: "Community Hope Kitchen",
                volunteerName: "Leo Martinez",
                createdAt: now.addingTimeInterval(-26 * 3600),
                completedAt: now.addingTimeInterval(-21 * 3600),
                notes: "Served at evening community dinner."
            )
        ]
    }
}
