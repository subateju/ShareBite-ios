import SwiftUI

/// Displays food rescue impact metrics, category breakdown, and active user role profile.
struct ImpactDashboardView: View {
    @EnvironmentObject private var store: ShareBiteStore
    @State private var showResetConfirm = false

    private var summary: ImpactSummary {
        store.impactSummary
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    profileCard
                    metricsGrid
                    categoryBreakdownCard
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Community Impact")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Reset Demo") {
                        showResetConfirm = true
                    }
                    .font(.subheadline)
                }
            }
            .confirmationDialog(
                "Restore sample donations?",
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button("Restore Sample Data", role: .destructive) {
                    store.resetSampleData()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: store.currentRole.systemImage)
                    .font(.largeTitle)
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.currentUserName)
                        .font(.headline)
                    Text(store.currentOrganization)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            Picker("Active Role", selection: $store.currentRole) {
                ForEach(UserRole.allCases) { role in
                    Text(role.rawValue).tag(role)
                }
            }
            .pickerStyle(.segmented)

            Text(store.currentRole.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var metricsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ImpactStatCard(
                title: "Meals Shared",
                value: "\(summary.totalMealsShared)",
                subtitle: "\(summary.completedDonationsCount) completed pickups",
                systemImage: "fork.knife.circle.fill",
                tint: .green
            )

            ImpactStatCard(
                title: "Food Rescued",
                value: String(format: "%.1f kg", summary.estimatedKgRescued),
                subtitle: "Diverted from waste",
                systemImage: "leaf.circle.fill",
                tint: .teal
            )

            ImpactStatCard(
                title: "CO₂ Avoided",
                value: String(format: "%.1f kg", summary.estimatedCO2SavedKg),
                subtitle: "Estimated emissions",
                systemImage: "cloud.sun.fill",
                tint: .blue
            )

            ImpactStatCard(
                title: "Active Now",
                value: "\(summary.activeListingsCount + summary.inTransitCount)",
                subtitle: "\(summary.inTransitCount) in transit",
                systemImage: "box.truck.fill",
                tint: .orange
            )
        }
    }

    private var categoryBreakdownCard: some View {
        let breakdown = store.servingsByCategory()
        let maxServings = max(1, breakdown.map(\.servings).max() ?? 1)

        return VStack(alignment: .leading, spacing: 12) {
            Text("Servings by Category")
                .font(.headline)

            if breakdown.isEmpty {
                Text("No active or completed servings recorded yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(breakdown, id: \.category) { entry in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label(entry.category.rawValue, systemImage: entry.category.systemImage)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(entry.category.tintColor)
                            Spacer()
                            Text("\(entry.servings) servings")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }

                        GeometryReader { geo in
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(entry.category.tintColor.opacity(0.2))
                                .overlay(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .fill(entry.category.tintColor)
                                        .frame(width: geo.size.width * CGFloat(entry.servings) / CGFloat(maxServings))
                                }
                        }
                        .frame(height: 8)
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
