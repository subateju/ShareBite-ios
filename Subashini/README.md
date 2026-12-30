# ShareBite – Food Sharing and Donation Management System

ShareBite is a native iOS (SwiftUI) application for coordinating surplus food donations between **Donors** (bakeries, restaurants, grocers, community kitchens), **Recipients** (shelters, food banks, individuals), and **Volunteers** (pickup & delivery drivers).

## Features

- **Explore Donations**: Search and filter surplus food listings by category (`Fresh Produce`, `Bakery`, `Cooked Meals`, `Dairy & Eggs`, `Pantry Staples`, `Beverages`), dietary/allergen tags (`Vegetarian`, `Vegan`, `Gluten-Free`, `Halal`, `Nut-Free`, `Dairy-Free`), and availability, with expiration urgency badges.
- **Share Surplus Food**: Guided donation posting form with servings count, quantity description, pickup window, best-before timestamp, dietary tags, and handling notes.
- **Activity Hub & Lifecycle Tracking**: Full workflow progression (`Available` → `Claimed` → `In Transit` → `Completed` / `Expired`) with volunteer assignment, claim release, and swipe actions.
- **Community Impact Dashboard**: Tracks total meals shared, estimated kilograms of food rescued, estimated CO₂ emissions avoided, servings breakdown by category, and active role switching (`Donor`, `Recipient`, `Volunteer`).
- **Local Persistence**: Automatically saves and reloads listings as JSON in the app's Documents directory, with pre-seeded sample data and a demo reset option.

## Project Structure

- `ShareBite/ShareBiteApp.swift` — App entry point and `ShareBiteStore` environment setup
- `ShareBite/Models/FoodModels.swift` — Domain models (`FoodDonation`, `FoodCategory`, `DietaryTag`, `DonationStatus`, `UserRole`, `ImpactSummary`)
- `ShareBite/Store/ShareBiteStore.swift` — State management, lifecycle transitions, filtering, impact calculations, and JSON persistence
- `ShareBite/Views/` — SwiftUI screens (`ContentView`, `ExploreDonationsView`, `PostDonationView`, `ActivityHubView`, `ImpactDashboardView`, `DonationDetailView`) and reusable components
- `ShareBiteTests/ShareBiteStoreTests.swift` — Unit tests for persistence, donation lifecycle, expiration, filtering, and impact metrics

## Building & Running Tests

Open `ShareBite.xcodeproj` in Xcode (iOS 17.0+), or run tests from the command line:

```bash
xcodebuild test -project ShareBite.xcodeproj -scheme ShareBite -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```
