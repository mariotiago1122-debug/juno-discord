import Foundation
import Combine
import MapKit

@MainActor
final class PlaceSearchService: ObservableObject {
    @Published var results: [MKMapItem] = []
    @Published var isSearching = false
    @Published var errorMessage: String?

    func search(_ query: String) async {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { results = []; return }
        isSearching = true
        defer { isSearching = false }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = term
        do {
            let response = try await MKLocalSearch(request: request).start()
            results = response.mapItems
            errorMessage = results.isEmpty ? "No matching places found." : nil
        } catch {
            errorMessage = error.localizedDescription
            results = []
        }
    }
}
