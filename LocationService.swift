import Foundation
import Combine
import CoreLocation
import MapKit

@MainActor
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var authorization: CLAuthorizationStatus = .notDetermined
    @Published private(set) var realLocation: CLLocation?
    @Published var selectedCoordinate = CoordinateValue(latitude: 52.5200, longitude: 13.4050)
    @Published var isPreviewSessionActive = false
    @Published var statusMessage = "Choose a destination to preview it inside Juno."

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        authorization = manager.authorizationStatus
    }

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    func startUpdates() {
        guard authorization == .authorizedAlways || authorization == .authorizedWhenInUse else {
            requestPermission()
            return
        }
        manager.startUpdatingLocation()
    }

    func stopUpdates() {
        manager.stopUpdatingLocation()
    }

    func select(_ coordinate: CoordinateValue) {
        guard coordinate.isValid else { return }
        selectedCoordinate = coordinate
        if isPreviewSessionActive {
            statusMessage = "Preview destination updated. This affects Juno GPS only."
        }
    }

    /// This is an in-app preview only. iOS does not expose a public API for
    /// overriding Core Location results in other installed applications.
    func startPreview() {
        isPreviewSessionActive = true
        statusMessage = "In-app location preview active. Other apps still receive system location."
    }

    func stopPreview() {
        isPreviewSessionActive = false
        statusMessage = "Preview stopped. System location was never changed."
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        if authorization == .authorizedAlways || authorization == .authorizedWhenInUse {
            manager.startUpdatingLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        realLocation = locations.last
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        statusMessage = "Location unavailable: \(error.localizedDescription)"
    }
}
