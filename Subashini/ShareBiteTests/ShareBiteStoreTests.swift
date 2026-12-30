import XCTest
@testable import ShareBite

@MainActor
final class ShareBiteStoreTests: XCTestCase {
    private var tempURL: URL!

    override func setUp() {
        super.setUp()
        tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("sharebite_test_\(UUID().uuidString).json")
    }

    override func tearDown() {
        if let tempURL {
            try? FileManager.default.removeItem(at: tempURL)
        }
        super.tearDown()
    }

    func testSeedIfEmptyPopulatesSampleDonationsAndPersists() {
        let store = ShareBiteStore(storageURL: tempURL, seedIfEmpty: true)
        XCTAssertFalse(store.donations.isEmpty)
        XCTAssertTrue(FileManager.default.fileExists(atPath: tempURL.path))

        let reloaded = ShareBiteStore(storageURL: tempURL, seedIfEmpty: false)
        XCTAssertEqual(reloaded.donations.count, store.donations.count)
    }

    func testAddClaimTransitCompleteAndCancelWorkflow() {
        let store = ShareBiteStore(storageURL: tempURL, seedIfEmpty: false)
        let now = Date()

        let created = store.addDonation(
            title: "Fresh Salad Bowls",
            details: "Mixed greens and quinoa",
            category: .cookedMeals,
            quantityDescription: "12 bowls",
            servingsCount: 12,
            donorName: "Alex",
            donorOrganization: "Green Cafe",
            pickupLocation: "10 Main St",
            pickupWindowStart: now.addingTimeInterval(600),
            pickupWindowEnd: now.addingTimeInterval(3600),
            expiresAt: now.addingTimeInterval(7200),
            dietaryTags: [.vegan, .glutenFree]
        )

        XCTAssertEqual(created.status, .available)
        XCTAssertEqual(store.donations.count, 1)

        // Claim
        XCTAssertTrue(store.claimDonation(id: created.id, recipientName: "Hope Shelter"))
        XCTAssertEqual(store.donations.first?.status, .claimed)
        XCTAssertEqual(store.donations.first?.claimedBy, "Hope Shelter")

        // Cannot claim twice
        XCTAssertFalse(store.claimDonation(id: created.id, recipientName: "Another Shelter"))

        // Cancel claim restores availability
        XCTAssertTrue(store.cancelClaim(id: created.id))
        XCTAssertEqual(store.donations.first?.status, .available)
        XCTAssertNil(store.donations.first?.claimedBy)

        // Re-claim, mark in transit, and complete
        XCTAssertTrue(store.claimDonation(id: created.id, recipientName: "Hope Shelter"))
        XCTAssertTrue(store.markInTransit(id: created.id, volunteerName: "Priya"))
        XCTAssertEqual(store.donations.first?.status, .inTransit)
        XCTAssertEqual(store.donations.first?.volunteerName, "Priya")

        XCTAssertTrue(store.markCompleted(id: created.id, completedAt: now))
        XCTAssertEqual(store.donations.first?.status, .completed)
        XCTAssertNotNil(store.donations.first?.completedAt)

        // Impact summary reflects completed servings
        let summary = store.impactSummary
        XCTAssertEqual(summary.totalMealsShared, 12)
        XCTAssertEqual(summary.completedDonationsCount, 1)
        XCTAssertEqual(summary.estimatedKgRescued, 5.4, accuracy: 0.001)
        XCTAssertEqual(summary.estimatedCO2SavedKg, 13.5, accuracy: 0.001)
    }

    func testExpireOverdueDonationsMarksPastAvailableListingsExpired() {
        let store = ShareBiteStore(storageURL: tempURL, seedIfEmpty: false)
        let now = Date()

        let overdue = store.addDonation(
            title: "Day-Old Pastries",
            details: "Assorted muffins",
            category: .bakery,
            quantityDescription: "1 box",
            servingsCount: 10,
            donorName: "Sam",
            donorOrganization: "Corner Bakery",
            pickupLocation: "5 Pine St",
            pickupWindowStart: now.addingTimeInterval(-7200),
            pickupWindowEnd: now.addingTimeInterval(-3600),
            expiresAt: now.addingTimeInterval(-600),
            dietaryTags: [.vegetarian]
        )

        XCTAssertFalse(store.claimDonation(id: overdue.id, recipientName: "Shelter"))

        store.expireOverdueDonations(now: now)
        XCTAssertEqual(store.donations.first?.status, .expired)
    }

    func testFilteringBySearchCategoryAndDietaryTag() {
        let store = ShareBiteStore(storageURL: tempURL, seedIfEmpty: true)

        let veganMeals = store.filteredDonations(
            searchText: "Mediterranean",
            category: .cookedMeals,
            dietaryFilter: .vegan,
            statusFilter: .claimed
        )
        XCTAssertEqual(veganMeals.count, 1)
        XCTAssertEqual(veganMeals.first?.title, "Mediterranean Chickpea & Rice Bowls")

        let bakeryAvailable = store.filteredDonations(
            category: .bakery,
            statusFilter: .available
        )
        XCTAssertEqual(bakeryAvailable.count, 1)
        XCTAssertEqual(bakeryAvailable.first?.title, "Artisan Sourdough & Croissants")
    }

    func testDeleteDonationRemovesItemAndPersists() {
        let store = ShareBiteStore(storageURL: tempURL, seedIfEmpty: true)
        let initialCount = store.donations.count
        guard let firstID = store.donations.first?.id else {
            return XCTFail("Expected seeded donations")
        }

        store.deleteDonation(id: firstID)
        XCTAssertEqual(store.donations.count, initialCount - 1)

        let reloaded = ShareBiteStore(storageURL: tempURL, seedIfEmpty: false)
        XCTAssertEqual(reloaded.donations.count, initialCount - 1)
    }
}
