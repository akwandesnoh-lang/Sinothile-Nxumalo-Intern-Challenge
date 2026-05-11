import Foundation
import Combine

/// ViewModel managing the load shedding schedule data and user interactions
class ScheduleViewModel: ObservableObject {

    @Published var areas: [Area] = []
    @Published var selectedSchedule: Schedule?
    @Published var favouriteIds: [String] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let apiService = APIService.shared
    private let storageService = StorageService.shared

    // FIX (Bug 1): Original code stored a closure as a property AND had the closure
    // capture `self` strongly. Because `self` owns the property and the property
    // (closure) owns `self` back, neither can ever be released by ARC — a retain cycle.
    // Fix: [weak self] so the closure holds only a weak (non-owning) reference.
    // If self is already gone, guard exits early safely.
    private var onDataLoaded: (() -> Void)?

    init() {
        self.onDataLoaded = { [weak self] in
            guard let self else { return }
            print("Data loaded! Found \(self.areas.count) areas.")
            self.updateFavourites()
        }

        loadFavourites()
    }

    /// Load all areas from the API
    func loadAreas() {
        isLoading = true
        errorMessage = nil

        // FIX (Bug 2): APIService fires its completion on a background thread.
        // @Published property changes MUST happen on the main thread — SwiftUI
        // renders views in response to these changes and rendering is main-thread-only.
        // Without DispatchQueue.main.async, Xcode warns and the UI can crash or glitch.
        // [weak self] also prevents a retain cycle with the closure capture.
        apiService.fetchAreas { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                switch result {
                case .success(let fetchedAreas):
                    self.areas = fetchedAreas
                    self.isLoading = false
                    self.onDataLoaded?()

                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                    print("Failed to load areas: \(error)")
                }
            }
        }
    }

    /// Load schedule for a specific area
    func loadSchedule(for areaId: String) {
        isLoading = true

        // FIX (Bug 2) continued: same main-thread dispatch for schedule loading
        apiService.fetchSchedule(for: areaId) { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                switch result {
                case .success(let schedule):
                    self.selectedSchedule = schedule
                    self.isLoading = false

                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }

    /// Toggle favourite status for an area
    func toggleFavourite(areaId: String) {
        let isFav = storageService.toggleFavourite(areaId: areaId)
        if isFav {
            favouriteIds.append(areaId)
        } else {
            favouriteIds.removeAll { $0 == areaId }
        }
    }

    /// Check if an area is favourited
    func isFavourite(areaId: String) -> Bool {
        return favouriteIds.contains(areaId)
    }

    // MARK: - Private

    private func loadFavourites() {
        favouriteIds = storageService.getFavourites()
    }

    private func updateFavourites() {
        favouriteIds = storageService.getFavourites()
    }
}
