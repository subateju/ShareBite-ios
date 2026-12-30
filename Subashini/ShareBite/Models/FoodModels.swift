import Foundation
import SwiftUI

/// Represents the active persona in the ShareBite ecosystem.
enum UserRole: String, CaseIterable, Identifiable, Codable {
    case donor = "Donor"
    case recipient = "Recipient"
    case volunteer = "Volunteer"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .donor: return "heart.circle.fill"
        case .recipient: return "bag.circle.fill"
        case .volunteer: return "car.circle.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .donor: return "Post surplus food & track pickups"
        case .recipient: return "Discover & claim nearby meals"
        case .volunteer: return "Deliver claimed food to recipients"
        }
    }
}

/// Categories of surplus food available for sharing.
enum FoodCategory: String, CaseIterable, Identifiable, Codable {
    case produce = "Fresh Produce"
    case bakery = "Bakery"
    case cookedMeals = "Cooked Meals"
    case dairy = "Dairy & Eggs"
    case pantry = "Pantry Staples"
    case beverages = "Beverages"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .produce: return "leaf.fill"
        case .bakery: return "birthday.cake.fill"
        case .cookedMeals: return "fork.knife"
        case .dairy: return "drop.fill"
        case .pantry: return "shippingbox.fill"
        case .beverages: return "cup.and.saucer.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .produce: return .green
        case .bakery: return .orange
        case .cookedMeals: return .red
        case .dairy: return .blue
        case .pantry: return .brown
        case .beverages: return .teal
        }
    }
}

/// Dietary and allergen tags for safe food matching.
enum DietaryTag: String, CaseIterable, Identifiable, Codable, Hashable {
    case vegetarian = "Vegetarian"
    case vegan = "Vegan"
    case glutenFree = "Gluten-Free"
    case halal = "Halal"
    case nutFree = "Nut-Free"
    case dairyFree = "Dairy-Free"

    var id: String { rawValue }
}

/// Lifecycle status of a food donation listing.
enum DonationStatus: String, CaseIterable, Identifiable, Codable {
    case available = "Available"
    case claimed = "Claimed"
    case inTransit = "In Transit"
    case completed = "Completed"
    case expired = "Expired"

    var id: String { rawValue }

    var tintColor: Color {
        switch self {
        case .available: return .green
        case .claimed: return .blue
        case .inTransit: return .orange
        case .completed: return .secondary
        case .expired: return .red
        }
    }

    var systemImage: String {
        switch self {
        case .available: return "checkmark.circle.fill"
        case .claimed: return "hand.raised.fill"
        case .inTransit: return "box.truck.fill"
        case .completed: return "checkmark.seal.fill"
        case .expired: return "clock.badge.exclamationmark.fill"
        }
    }
}

/// Core model representing a food donation listing.
struct FoodDonation: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var details: String
    var category: FoodCategory
    var quantityDescription: String
    var servingsCount: Int
    var donorName: String
    var donorOrganization: String
    var pickupLocation: String
    var pickupWindowStart: Date
    var pickupWindowEnd: Date
    var expiresAt: Date
    var dietaryTags: [DietaryTag]
    var status: DonationStatus
    var claimedBy: String?
    var volunteerName: String?
    var createdAt: Date
    var completedAt: Date?
    var notes: String

    init(
        id: UUID = UUID(),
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
        dietaryTags: [DietaryTag] = [],
        status: DonationStatus = .available,
        claimedBy: String? = nil,
        volunteerName: String? = nil,
        createdAt: Date = Date(),
        completedAt: Date? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.title = title
        self.details = details
        self.category = category
        self.quantityDescription = quantityDescription
        self.servingsCount = servingsCount
        self.donorName = donorName
        self.donorOrganization = donorOrganization
        self.pickupLocation = pickupLocation
        self.pickupWindowStart = pickupWindowStart
        self.pickupWindowEnd = pickupWindowEnd
        self.expiresAt = expiresAt
        self.dietaryTags = dietaryTags
        self.status = status
        self.claimedBy = claimedBy
        self.volunteerName = volunteerName
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.notes = notes
    }

    /// Returns true if the donation expires within the next 4 hours and is not yet completed/expired.
    func isExpiringSoon(relativeTo now: Date = Date()) -> Bool {
        guard status == .available || status == .claimed else { return false }
        let remaining = expiresAt.timeIntervalSince(now)
        return remaining > 0 && remaining <= 4 * 3600
    }

    /// Returns true if the expiration timestamp has passed.
    func isPastExpiration(relativeTo now: Date = Date()) -> Bool {
        expiresAt <= now
    }

    /// Human-readable time remaining until expiration.
    func timeRemainingText(relativeTo now: Date = Date()) -> String {
        let interval = expiresAt.timeIntervalSince(now)
        if interval <= 0 {
            return "Expired"
        }
        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60
        if hours >= 24 {
            let days = hours / 24
            return "\(days)d left"
        } else if hours > 0 {
            return "\(hours)h \(minutes)m left"
        } else {
            return "\(max(1, minutes))m left"
        }
    }
}

/// Aggregated community impact metrics computed from completed and active donations.
struct ImpactSummary: Equatable {
    let totalMealsShared: Int
    let completedDonationsCount: Int
    let activeListingsCount: Int
    let inTransitCount: Int
    let estimatedKgRescued: Double
    let estimatedCO2SavedKg: Double
}
