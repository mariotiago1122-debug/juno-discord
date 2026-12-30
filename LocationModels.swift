import Foundation
import SwiftData
import CoreLocation

struct CoordinateValue: Codable, Hashable {
    var latitude: Double
    var longitude: Double
    var altitude: Double = 0

    var clLocation: CLLocation {
        CLLocation(coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                   altitude: altitude, horizontalAccuracy: -1, verticalAccuracy: -1, timestamp: .now)
    }

    var formatted: String {
        String(format: "%.6f, %.6f", latitude, longitude)
    }

    var isValid: Bool {
        (-90...90).contains(latitude) && (-180...180).contains(longitude)
    }
}

@Model
final class SavedPlace {
    var id: UUID
    var title: String
    var latitude: Double
    var longitude: Double
    var createdAt: Date
    var isFavorite: Bool

    init(title: String, latitude: Double, longitude: Double, isFavorite: Bool = true) {
        self.id = UUID()
        self.title = title
        self.latitude = latitude
        self.longitude = longitude
        self.createdAt = .now
        self.isFavorite = isFavorite
    }

    var coordinate: CoordinateValue {
        CoordinateValue(latitude: latitude, longitude: longitude)
    }
}

@Model
final class RoutePlan {
    var id: UUID
    var name: String
    var waypointsData: Data
    var createdAt: Date

    init(name: String, waypoints: [CoordinateValue]) {
        self.id = UUID()
        self.name = name
        self.waypointsData = (try? JSONEncoder().encode(waypoints)) ?? Data()
        self.createdAt = .now
    }

    var waypoints: [CoordinateValue] {
        (try? JSONDecoder().decode([CoordinateValue].self, from: waypointsData)) ?? []
    }
}
