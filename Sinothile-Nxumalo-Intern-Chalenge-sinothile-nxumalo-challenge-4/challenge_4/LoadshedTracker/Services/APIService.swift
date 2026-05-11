import Foundation

/// Service responsible for fetching load shedding data.
/// Currently uses bundled mock data, but designed to be swapped for a real API.
class APIService {

    static let shared = APIService()

    private init() {}

    /// Fetch all areas from the data source
    func fetchAreas(completion: @escaping (Result<[Area], Error>) -> Void) {
        // Simulate network delay — in production this would be URLSession.dataTask
        DispatchQueue.global(qos: .background).asyncAfter(deadline: .now() + 0.5) {
            guard let url = Bundle.main.url(forResource: "schedules", withExtension: "json") else {
                completion(.failure(APIError.fileNotFound))
                return
            }

            do {
                let data = try Data(contentsOf: url)

                // FIX (Bug 4): The JSON uses snake_case keys ("area_id", "last_updated",
                // "start_time", "end_time") but Swift properties use camelCase.
                // Without this strategy, JSONDecoder throws keyNotFound for every
                // snake_case key and decoding fails — the area list is always empty.
                // .convertFromSnakeCase automatically converts "area_id" → "areaId".
                let decoder = JSONDecoder()
                decoder.keyDecodingStrategy = .convertFromSnakeCase

                let response = try decoder.decode(APIResponse.self, from: data)
                completion(.success(response.areas))
            } catch {
                completion(.failure(error))
            }
        }
    }

    /// Fetch schedule for a specific area
    func fetchSchedule(for areaId: String, completion: @escaping (Result<Schedule, Error>) -> Void) {
        DispatchQueue.global(qos: .background).asyncAfter(deadline: .now() + 0.3) {
            guard let url = Bundle.main.url(forResource: "schedules", withExtension: "json") else {
                completion(.failure(APIError.fileNotFound))
                return
            }

            do {
                let data = try Data(contentsOf: url)

                // FIX (Bug 4) continued: same snake_case strategy for schedule decoding
                let decoder = JSONDecoder()
                decoder.keyDecodingStrategy = .convertFromSnakeCase

                let response = try decoder.decode(APIResponse.self, from: data)

                if let schedule = response.schedules.first(where: { $0.areaId == areaId }) {
                    completion(.success(schedule))
                } else {
                    completion(.failure(APIError.scheduleNotFound))
                }
            } catch {
                completion(.failure(error))
            }
        }
    }
}

// MARK: - Supporting Types

struct APIResponse: Codable {
    let areas: [Area]
    let schedules: [Schedule]
}

enum APIError: LocalizedError {
    case fileNotFound
    case scheduleNotFound
    case decodingFailed

    var errorDescription: String? {
        switch self {
        case .fileNotFound:
            return "Could not find the data file. Please reinstall the app."
        case .scheduleNotFound:
            return "No schedule found for this area."
        case .decodingFailed:
            return "Failed to read schedule data. The format may have changed."
        }
    }
}
