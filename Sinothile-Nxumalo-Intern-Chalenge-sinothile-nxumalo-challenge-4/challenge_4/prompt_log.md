# AI Prompt Log — Challenge 4

This is my complete interaction history with Claude (Anthropic) while working through Challenge 4.

---

## Session 1 — Reading the Codebase

**My prompt:**
> I have a broken iOS app called LoadshedTracker. I cannot run it because I am on Windows and do not have a Mac. Can you read through all the Swift files and tell me what bugs exist and what they mean from a user's perspective?

**AI response summary:**
Claude read all 7 source files and the JSON mock data file. It identified 5 bugs that were already marked in code comments and explained what each one causes from the user's perspective. It pointed out that Bug 4 (the JSON key mismatch) was the most critical — without it fixed, no data loads at all, which means the other bugs would not even be visible to a user.

**What I did with this:**
Before asking for any fixes, I asked Claude to explain each bug in plain language so I understood the problem. I did not want to copy fixes I could not explain.

---

## Session 2 — Understanding Threads (Bug 2)

**My prompt:**
> I don't understand why updating a variable from a background thread causes a crash. Can you explain what "main thread" and "background thread" mean to someone who has never heard of threads?

**AI response summary:**
Claude used an analogy: the main thread is like the single cashier at a till — they can only do one thing at a time (serve customers = draw the UI). If you make that cashier also go to the stockroom (fetch data from the network), the customer queue stops moving (UI freezes). So you hire a second person for the stockroom (background thread). But only the cashier is allowed to interact with customers — the background worker must hand the result back to the cashier (`DispatchQueue.main.async`) before anything can be shown on screen.

**My follow-up:**
> Why does it crash rather than just work slowly?

**AI response:**
SwiftUI does not just warn — in some cases it crashes because two threads try to read and write the same screen buffer simultaneously. The OS kills the process to prevent corrupted output. It is not a performance issue, it is a safety violation.

**What I changed:**
This made the fix obvious. `DispatchQueue.main.async` is not optional — it is a hard requirement.

---

## Session 3 — The Timezone Bug (Bug 3)

**My prompt:**
> The JSON already has "+02:00" in the time strings. Why does Swift still show the wrong time? Shouldn't it read the +02:00 and know it's SAST automatically?

**AI response summary:**
Claude explained the distinction: `ISO8601DateFormatter` correctly reads the `+02:00` offset when parsing the string. But Swift's `Date` type always strips the timezone and stores the moment as UTC internally — that is how the type is designed. The timezone you set on the parser is for output, not for parsing timezone-aware strings. The bug is in the display formatters (`DateFormatter`) which were then explicitly told to display UTC. So: parsing was correct, internal storage was correct (UTC), but the display was wrong.

**My follow-up:**
> So if I just remove the UTC line from the display formatter, would it use the device timezone by default?

**AI response:**
Yes — `DateFormatter.timeZone` defaults to the device's current timezone if not set. But for this app, hardcoding `Africa/Johannesburg` is more correct than relying on the device timezone, because load shedding schedules are always in SAST regardless of where the user's device is set.

**Where I pushed back:**
I initially thought `.current` was the right fix because most users would be in South Africa. Claude agreed it would work for most users but raised the edge case of a user travelling abroad with a non-SAST device. I agreed and used `Africa/Johannesburg` explicitly.

---

## Session 4 — Shared ViewModel (Bug 5b)

**My prompt:**
> I understand the wrong key bug. But for Bug 5b, why doesn't SwiftUI see that ScheduleListView and FavouritesView are using the same class and automatically share the instance?

**AI response summary:**
SwiftUI is explicit by design — it does not infer shared ownership. `@StateObject` is a declaration that means "create a new instance here and own it." Three `@StateObject` declarations creates three instances. SwiftUI has no way to know you want them shared unless you explicitly inject it with `@EnvironmentObject`. The fix is to declare ownership once (`@StateObject` in ContentView) and then tell the environment to distribute it (`.environmentObject()`).

**My follow-up:**
> What is the difference between `@ObservedObject` and `@EnvironmentObject`? Could I pass it as a function parameter instead?

**AI response:**
`@ObservedObject` is for passing a ViewModel directly as a parameter to one child view. `@EnvironmentObject` injects it into the entire subtree so any descendant at any depth can read it without intermediate views forwarding it. For two levels deep, `@ObservedObject` is fine. For three or more levels, `@EnvironmentObject` avoids "prop drilling" — passing a variable through views that do not need it just to reach a deeper view.

**My decision:**
With `ContentView → ScheduleListView → AreaDetailView` being three levels, I used `@EnvironmentObject`.

---

## Session 5 — Choosing the Feature

**My prompt:**
> Which feature should I implement — Search, Notifications, or Offline Support? I have about 2 hours left and I'm on Windows so I can't test the app.

**AI response:**
Claude recommended Option A (Search & Filter) for three reasons: it requires no new system permissions, it is a pure computed property plus one SwiftUI modifier so it has the least surface area for untestable bugs, and it directly improves the primary user journey.

**Where I pushed back:**
I asked whether the panel would prefer to see Notifications or Offline Support because they seem more technically impressive. Claude's response: complexity you cannot explain or test is worse than simplicity you understand completely. A search feature I can walk through line by line is more valuable in an interview than a notification feature I cannot demo.

**My decision:** Option A. I agreed with the reasoning.

---

## What I Rejected or Modified

- **Rejected:** Using `.current` for the timezone in Bug 3 — pushed back and used `Africa/Johannesburg` instead for correctness
- **Modified:** Bug 1's `guard let self = self else { return }` was updated to the Swift 5.3+ shorthand `guard let self else { return }` after I asked which syntax was more current
- **Questioned:** Whether to keep the `onDataLoaded` closure at all since it only calls `updateFavourites()`. Claude acknowledged it was redundant but keeping it and fixing it properly (with `[weak self]`) shows I found and understood the bug rather than skipping it
