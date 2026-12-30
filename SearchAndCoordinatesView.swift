import SwiftUI
import MapKit

struct SearchView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var location: LocationService
    @StateObject private var search = PlaceSearchService()
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Places") {
                    ForEach(Array(search.results.enumerated()), id: \.offset) { _, item in
                        Button {
                            let c = item.placemark.coordinate
                            location.select(CoordinateValue(latitude: c.latitude, longitude: c.longitude))
                            dismiss()
                        } label: {
                            VStack(alignment: .leading) {
                                Text(item.name ?? "Unnamed place").foregroundStyle(.primary)
                                Text(item.placemark.title ?? "").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    if let error = search.errorMessage { Text(error).foregroundStyle(.secondary) }
                }
                Section("Coordinates") {
                    Text("You can also enter latitude and longitude from the coordinate editor.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .searchable(text: $query, prompt: "Search city, address or landmark")
            .onSubmit(of: .search) { Task { await search.search(query) } }
            .onChange(of: query) { _, value in
                guard value.count > 2 else { return }
                Task { try? await Task.sleep(for: .milliseconds(350)); await search.search(value) }
            }
            .navigationTitle("Find a place")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
    }
}

struct CoordinateEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var location: LocationService
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Enter coordinates") {
                    TextField("Latitude (−90 to 90)", text: $latitude).keyboardType(.decimalPad)
                    TextField("Longitude (−180 to 180)", text: $longitude).keyboardType(.decimalPad)
                }
                if let error { Text(error).foregroundStyle(.red) }
                Button("Apply coordinates") {
                    guard let lat = Double(latitude), let lon = Double(longitude) else {
                        error = "Enter valid decimal numbers."; return
                    }
                    let value = CoordinateValue(latitude: lat, longitude: lon)
                    guard value.isValid else { error = "Coordinates are outside the valid range."; return }
                    location.select(value); dismiss()
                }
            }
            .navigationTitle("Coordinate editor")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() } } }
        }
    }
}
