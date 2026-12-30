import SwiftUI

/// Reusable card displaying a food donation listing summary.
struct DonationCardView: View {
    let donation: FoodDonation

    private var pickupWindowString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return "\(formatter.string(from: donation.pickupWindowStart)) – \(formatter.string(from: donation.pickupWindowEnd))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(donation.category.tintColor.opacity(0.14))
                        .frame(width: 44, height: 44)
                    Image(systemName: donation.category.systemImage)
                        .font(.title3)
                        .foregroundStyle(donation.category.tintColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(donation.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Spacer()
                        statusBadge
                    }

                    Text(donation.donorOrganization.isEmpty ? donation.donorName : donation.donorOrganization)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            HStack(spacing: 12) {
                Label("\(donation.servingsCount) servings", systemImage: "person.2.fill")
                Label(pickupWindowString, systemImage: "clock")
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(donation.pickupLocation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer()

                if donation.isExpiringSoon() {
                    Text(donation.timeRemainingText())
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.orange.opacity(0.15))
                        .foregroundStyle(.orange)
                        .clipShape(Capsule())
                }
            }

            if !donation.dietaryTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(donation.dietaryTags) { tag in
                            Text(tag.rawValue)
                                .font(.caption2.weight(.medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color(.tertiarySystemFill))
                                .foregroundStyle(.secondary)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var statusBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: donation.status.systemImage)
            Text(donation.status.rawValue)
        }
        .font(.caption2.weight(.semibold))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(donation.status.tintColor.opacity(0.14))
        .foregroundStyle(donation.status.tintColor)
        .clipShape(Capsule())
    }
}
