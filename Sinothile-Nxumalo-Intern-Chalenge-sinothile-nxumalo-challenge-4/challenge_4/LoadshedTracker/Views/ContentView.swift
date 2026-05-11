import SwiftUI

/// Main app view with tab navigation.
///
/// FIX (Bug 5b): Original code used @StateObject in every view, creating a separate
/// ViewModel instance per view. @StateObject CREATES and OWNS a new instance each time.
/// Three views = three separate brains = favourites starred in one tab never appear
/// in another tab because they are watching completely different objects.
///
/// Fix: ONE @StateObject here (ContentView is the single owner). All child views
/// receive it via .environmentObject() and read it with @EnvironmentObject —
/// which reads the EXISTING shared instance, not a new one.
struct ContentView: View {

    @StateObject private var viewModel = ScheduleViewModel()

    var body: some View {
        TabView {
            ScheduleListView()
                .tabItem {
                    Label("Areas", systemImage: "map")
                }

            FavouritesView()
                .tabItem {
                    Label("Favourites", systemImage: "star.fill")
                }
        }
        .environmentObject(viewModel)
    }
}

/// Shows only favourite areas
struct FavouritesView: View {

    // FIX (Bug 5b): @EnvironmentObject reads the shared instance from ContentView.
    // It does NOT create a new ViewModel.
    @EnvironmentObject private var viewModel: ScheduleViewModel

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.areas.isEmpty && viewModel.isLoading {
                    VStack(spacing: 16) {
                        ProgressView()
                        Text("Loading areas...")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    let favouriteAreas = viewModel.areas.filter { viewModel.isFavourite(areaId: $0.id) }

                    if favouriteAreas.isEmpty {
                        ContentUnavailableView(
                            "No Favourites",
                            systemImage: "star.slash",
                            description: Text("Swipe left on any area to add it to your favourites.")
                        )
                    } else {
                        List(favouriteAreas) { area in
                            NavigationLink(destination: AreaDetailView(area: area)) {
                                AreaRowView(area: area, isFavourite: true)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Favourites")
            .onAppear {
                if viewModel.areas.isEmpty {
                    viewModel.loadAreas()
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
