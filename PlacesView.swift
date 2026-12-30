import SwiftUI
import SwiftData

struct PlacesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \SavedPlace.createdAt, order: .reverse) private var places: [SavedPlace]
    @EnvironmentObject private var location: LocationService

    var body: some View {
        NavigationStack {
            List {
                if places.isEmpty {
                    ContentUnavailableView("No saved places", systemImage: "bookmark",
                                           description: Text("Pin a coordinate from the map to keep it here."))
                }
                ForEach(places) { place in
                    Button {
                        location.select(place.coordinate)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(place.title).foregroundStyle(.primary)
                            Text(place.coordinate.formatted).font(.caption.monospaced()).foregroundStyle(.secondary)
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) { context.delete(place) } label: { Label("Delete", systemImage: "trash") }
                    }
                }
            }
            .navigationTitle("Saved places")
            .toolbar { EditButton() }
        }
    }
}
