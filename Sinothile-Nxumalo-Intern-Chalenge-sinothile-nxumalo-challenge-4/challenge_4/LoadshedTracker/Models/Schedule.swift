import Foundation

/// Represents a load shedding schedule for an area
struct Schedule: Identifiable, Codable {
    let id: String
    let areaId: String
    let slots: [TimeSlot]
    let lastUpdated: String  // ISO 8601 date string
}

/// A single load shedding time slot
struct TimeSlot: Identifiable, Codable {
    let id: String
    let startTime: String   // ISO 8601 datetime string
    let endTime: String     // ISO 8601 datetime string
    let stage: Int

    /// Parse the start time into a Date object
    var startDate: Date? {
        // ISO8601DateFormatter correctly reads the timezone offset in the string
        // (e.g. "+02:00") regardless of what we set on the formatter itself.
        // The resulting Date is always stored as UTC internally — that is how
        // Swift's Date type works. The display formatters below are what determine
        // which timezone the user actually sees.
        let formatter = ISO8601DateFormatter()
        return formatter.date(from: startTime)
    }

    /// Parse the end time into a Date object
    var endDate: Date? {
        let formatter = ISO8601DateFormatter()
        return formatter.date(from: endTime)
    }

    /// Formatted time range for display (e.g., "06:00 – 08:30")
    var displayTimeRange: String {
        guard let start = startDate, let end = endDate else {
            return "Unknown time"
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        // FIX (Bug 3): Original code forced UTC here, showing times 2 hours early.
        // Load shedding schedules are published in SAST (UTC+2). We use
        // Africa/Johannesburg explicitly rather than .current because the schedule
        // is always in SAST regardless of where the user's device is set.
        formatter.timeZone = TimeZone(identifier: "Africa/Johannesburg")

        return "\(formatter.string(from: start)) – \(formatter.string(from: end))"
    }

    /// Formatted date for display (e.g., "Mon 15 Jan")
    var displayDate: String {
        guard let start = startDate else { return "Unknown date" }

        let formatter = DateFormatter()
        formatter.dateFormat = "EEE d MMM"
        // FIX (Bug 3) continued: same timezone fix for date display
        formatter.timeZone = TimeZone(identifier: "Africa/Johannesburg")

        return formatter.string(from: start)
    }

    /// Whether this slot is currently active
    var isActive: Bool {
        guard let start = startDate, let end = endDate else { return false }
        let now = Date()
        return now >= start && now <= end
    }

    /// Whether this slot is in the future
    var isUpcoming: Bool {
        guard let start = startDate else { return false }
        return start > Date()
    }
}
