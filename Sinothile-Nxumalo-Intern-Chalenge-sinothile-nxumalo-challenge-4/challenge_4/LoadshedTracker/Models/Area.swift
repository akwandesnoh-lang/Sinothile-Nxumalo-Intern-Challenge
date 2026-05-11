import Foundation

/// Represents a geographic area/suburb with load shedding information
struct Area: Identifiable, Codable {
    let id: String
    let name: String
    let province: String
    let municipality: String
    let stage: Int  // Current load shedding stage (1-8)

    var stageDescription: String {
        if stage == 0 {
            return "No load shedding"
        }
        return "Stage \(stage)"
    }

    var stageColor: String {
        switch stage {
        case 0: return "green"
        case 1...2: return "yellow"
        case 3...4: return "orange"
        case 5...6: return "red"
        default: return "purple"
        }
    }
}
