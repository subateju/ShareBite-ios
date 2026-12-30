import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ShareBiteStore
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            ExploreDonationsView()
                .tabItem {
                    Label("Explore", systemImage: "leaf.circle.fill")
                }
                .tag(0)

            PostDonationView(onPosted: {
                selectedTab = 0
            })
            .tabItem {
                Label("Share Food", systemImage: "plus.circle.fill")
            }
            .tag(1)

            ActivityHubView()
                .tabItem {
                    Label("Activity", systemImage: "shippingbox.fill")
                }
                .tag(2)

            ImpactDashboardView()
                .tabItem {
                    Label("Impact", systemImage: "chart.bar.fill")
                }
                .tag(3)
        }
    }
}
