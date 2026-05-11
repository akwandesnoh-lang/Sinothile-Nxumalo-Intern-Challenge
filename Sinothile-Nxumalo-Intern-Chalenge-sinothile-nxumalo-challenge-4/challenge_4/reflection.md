# Reflection — Challenge 4

**Candidate:** Sinothile Nxumalo

---

## What Was the Hardest Part?

The hardest part was debugging code I could not run. I am on Windows and do not have access to a Mac or Xcode, so I could not launch the app, watch it crash, or use Instruments to confirm the memory leak. Everything had to be reasoned from reading the source code.

This forced me to trace through the code mentally — following a request from the view, through the ViewModel, into the service, and back — and ask "what could go wrong at each step?" That is harder than running the app and watching it break, but it made me read the code more carefully than I normally would.

The bug I found most conceptually difficult was Bug 3 (the timezone issue). I assumed that because the JSON strings already contained `+02:00`, Swift would automatically display the correct SAST time. Understanding the distinction between parsing (where the offset is read correctly and the moment is stored as UTC) and displaying (where you explicitly choose a timezone to format into) required me to think carefully about what `Date` actually is — a timezone-agnostic UTC value, not a human-readable time.

---

## What Would I Do Differently With More Time?

I would write unit tests first, before fixing anything. Each bug has a clear, testable expectation:

- Bug 3: Given `"2024-07-15T06:00:00+02:00"`, `displayTimeRange` should return `"06:00 – 08:30"` not `"04:00 – 06:30"`
- Bug 4: Given the JSON file, `fetchAreas` should return 10 areas with correctly decoded `areaId` values
- Bug 5a: After `addFavourite("area-001")`, `getFavourites()` should immediately return `["area-001"]`

Writing tests first would have made each fix verifiable without a Mac, and they would protect against regressions in future.

I would also refactor `APIService` to use `async/await` instead of completion closures. The manual `DispatchQueue.main.async` in Bug 2 is exactly the kind of problem `async/await` with `@MainActor` eliminates at compile time rather than runtime.

---

## What Did I Learn?

Three things I did not fully understand before this challenge:

**1. ARC and retain cycles.** I knew Swift has automatic memory management but had never seen a retain cycle in real code. Tracing the ownership chain — `self → closure → self` — and seeing how `[weak self]` interrupts it made this concrete and memorable.

**2. The difference between parsing a timezone and displaying in a timezone.** I used to assume that if data contains timezone information, the display will automatically be correct. Now I understand that `Date` always stores UTC internally and that the display timezone is a completely separate decision. This is the kind of subtle bug that would be easy to ship and hard to notice.

**3. SwiftUI's `@StateObject` vs `@EnvironmentObject` ownership model.** Before this I used whichever one seemed to work. Now I understand that `@StateObject` creates and owns an instance while `@EnvironmentObject` reads an existing one. The difference is not style — choosing the wrong one causes real bugs like Bug 5b where three views had three separate favourite lists and none of them talked to each other.
