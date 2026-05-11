# Challenge 4: Fix My Broken App — Submission

**Candidate:** Sinothile Nxumalo

---

## What the App Does

LoadshedTracker is an iOS app that shows South African load shedding schedules by suburb. Users can browse areas, view upcoming outage slots displayed in SAST (South African Standard Time), and save favourite areas that persist across app restarts.

---

## Bugs Found and Fixed

### Bug 1 — Memory Leak: Retain Cycle in ScheduleViewModel
**File:** `LoadshedTracker/ViewModels/ScheduleViewModel.swift`

**Symptom:** The ViewModel is never released from memory. Every time the user navigates, a new leaked instance accumulates. Over time memory grows until the OS terminates the app.

**Root cause:** A retain cycle. Swift uses ARC (Automatic Reference Counting) to manage memory — every object has a count of things pointing at it, and when that count hits zero the object is freed. Here, `self` (the ViewModel) owned a stored closure property, and that closure captured `self` strongly back. The cycle: `self → closure → self`. Neither count ever reaches zero, neither is ever freed.

**Fix:** `[weak self]` inside the closure. A weak reference does not increment the retain count, so ARC can still release `self`. Inside the closure, `self` becomes optional and is safely unwrapped with `guard let self`.

```swift
// Before — retain cycle, memory leak:
self.onDataLoaded = {
    self.updateFavourites()
}

// After — safe:
self.onDataLoaded = { [weak self] in
    guard let self else { return }
    self.updateFavourites()
}
```

---

### Bug 2 — Crash / UI Glitch: Updating UI from a Background Thread
**File:** `LoadshedTracker/ViewModels/ScheduleViewModel.swift`

**Symptom:** Xcode logs "Publishing changes from background threads is not allowed." List rows appear in wrong order or the app crashes unpredictably.

**Root cause:** `APIService` fires its completion block on `DispatchQueue.global` (a background thread). The ViewModel then wrote to `@Published` properties directly inside that block. SwiftUI rendering is main-thread-only — writing `@Published` properties from a background thread violates this and causes race conditions.

**Fix:** Wrap all `@Published` updates in `DispatchQueue.main.async { }`.

```swift
// After:
apiService.fetchAreas { [weak self] result in
    DispatchQueue.main.async {
        guard let self else { return }
        self.areas = fetchedAreas
        self.isLoading = false
    }
}
```

---

### Bug 3 — Wrong Times: Schedules Show 2 Hours Early
**File:** `LoadshedTracker/Models/Schedule.swift`

**Symptom:** A slot scheduled 06:00–08:30 SAST displays as 04:00–06:30. Every time is exactly 2 hours behind the real schedule.

**Root cause:** Swift's `Date` always stores time as UTC internally. When displaying, `DateFormatter` needs to be told which timezone to convert into. The original code forced `TimeZone(identifier: "UTC")` on all display formatters. South Africa is UTC+2 (SAST), so all displayed times appeared 2 hours too early.

**Fix:** Set display formatters to `Africa/Johannesburg`.

```swift
// Before — shows UTC (2 hours wrong):
formatter.timeZone = TimeZone(identifier: "UTC")

// After — shows SAST (correct):
formatter.timeZone = TimeZone(identifier: "Africa/Johannesburg")
```

---

### Bug 4 — No Data Loads: JSON Key Naming Mismatch
**File:** `LoadshedTracker/Services/APIService.swift`

**Symptom:** The area list is always empty. Sometimes shows a decoding error even though the JSON file is present.

**Root cause:** `schedules.json` uses `snake_case` keys (`"area_id"`, `"start_time"`, `"end_time"`, `"last_updated"`) but Swift model properties use `camelCase` (`areaId`, `startTime`, etc.). `JSONDecoder` does exact string matching by default — `"area_id"` does not match `areaId` — so it throws a `keyNotFound` error and decoding fails entirely.

**Fix:** One line added to the decoder:

```swift
let decoder = JSONDecoder()
decoder.keyDecodingStrategy = .convertFromSnakeCase  // ← added
let response = try decoder.decode(APIResponse.self, from: data)
```

---

### Bug 5 — Favourites Broken: Two Related Issues

**Bug 5a — Wrong UserDefaults key** (`LoadshedTracker/Services/StorageService.swift`)

**Symptom:** Favourites vanish every time the app is force-quit and reopened.

**Root cause:** `addFavourite` wrote to key `"savedFavourites"` but `getFavourites` read from `"userFavourites"` — a completely different key. Reads always returned an empty array because nothing was ever written to `"userFavourites"`.

**Fix:** Use the `favouritesKey` constant in `getFavourites`.

```swift
// Before — reads from wrong key:
return defaults.stringArray(forKey: "userFavourites") ?? []

// After — reads from same key used for writing:
return defaults.stringArray(forKey: favouritesKey) ?? []
```

---

**Bug 5b — Three Separate ViewModels** (`LoadshedTracker/Views/ContentView.swift`, `AreaDetailView.swift`)

**Symptom:** Starring an area in the Areas tab never appears in the Favourites tab, even within the same session.

**Root cause:** Every view used `@StateObject private var viewModel = ScheduleViewModel()`. `@StateObject` creates and owns a brand new ViewModel instance. Three views = three separate objects with three separate `favouriteIds` arrays. Updating one had no effect on the others.

**Fix:** Create one ViewModel in `ContentView` with `@StateObject`. Inject it into all children via `.environmentObject()`. Children read it with `@EnvironmentObject` — which reads the shared instance, not a new one.

```swift
// ContentView — single owner:
@StateObject private var viewModel = ScheduleViewModel()
TabView { ... }.environmentObject(viewModel)

// All child views — shared reader:
@EnvironmentObject private var viewModel: ScheduleViewModel
```

---

## Feature Added: Search & Filter (Option A)

**File:** `LoadshedTracker/Views/ScheduleListView.swift`

I chose Option A because it improves the most common user journey (finding your suburb) and fits cleanly into the existing architecture with minimal new code.

**What was implemented:**
- `.searchable(text: $searchText, prompt: "Search by area, city or province")` — native iOS search bar in one line
- `filteredAreas` computed property filters across area name, municipality, and province
- `localizedCaseInsensitiveContains` — handles upper/lowercase and accented characters
- `ContentUnavailableView.search(text:)` — standard iOS 17 "No Results" empty state

---

## Architectural Decisions

**Why `@EnvironmentObject` over parameter injection?**
Passing the ViewModel as a parameter to every view forces intermediate views to receive and forward it even if they don't use it ("prop drilling"). With three levels of navigation, `@EnvironmentObject` is cleaner.

**Why dispatch to main thread in the ViewModel, not the Service?**
The Service is a pure I/O layer with no opinion about how results are used. The ViewModel knows it updates `@Published` properties and therefore knows it needs the main thread. Keeping the responsibility close to where it matters.

**Why `Africa/Johannesburg` not `.current` (device timezone)?**
Load shedding schedules are always published in SAST. A user travelling abroad still needs to see schedules in SAST, not their device's local timezone.

---

## What I Would Improve With More Time

- Refactor `APIService` to use `async/await` — eliminates manual `DispatchQueue.main.async` calls entirely
- Write unit tests for `filteredAreas` and timezone formatting — both are pure functions ideal for testing
- Sort slots chronologically — real APIs may not return them in order
- Scope schedule-loading state to `AreaDetailView` — prevents `selectedSchedule` conflicts when navigating between areas
