import SwiftUI
import SwiftData

struct RoutesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \RoutePlan.createdAt, order: .reverse) private var routes: [RoutePlan]
    @EnvironmentObject private var location: LocationService
    @State private var name = "My route"
    @State private var routePoints: [CoordinateValue] = []
    @State private var playing = false
    @State private var task: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            List {
                Section("Route builder") {
                    TextField("Route name", text: $name)
                    Button { routePoints.append(location.selectedCoordinate) } label: {
                        Label("Add selected map point", systemImage: "plus.circle")
                    }
                    Text("\(routePoints.count) waypoints").foregroundStyle(.secondary)
                    ForEach(Array(routePoints.enumerated()), id: \.offset) { index, point in
                        HStack {
                            Text("\(index + 1). \(point.formatted)").font(.caption.monospaced())
                            Spacer()
                            Button(role: .destructive) { routePoints.remove(at: index) } label: { Image(systemName: "minus.circle") }
                        }
                    }
                    Button("Save route") {
                        guard routePoints.count >= 2 else { return }
                        context.insert(RoutePlan(name: name, waypoints: routePoints))
                        routePoints = []
                    }.disabled(routePoints.count < 2)
                }
                Section("Saved routes") {
                    ForEach(routes) { route in
                        VStack(alignment: .leading) {
                            Text(route.name)
                            Text("\(route.waypoints.count) waypoints").font(.caption).foregroundStyle(.secondary)
                            HStack {
                                Button("Preview route") { play(route.waypoints) }
                                Button(role: .destructive) { context.delete(route) } label: { Image(systemName: "trash") }
                            }.font(.caption)
                        }
                    }
                }
            }
            .navigationTitle("Routes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(playing ? "Stop" : "Pause") {
                        if playing { task?.cancel(); playing = false } else { task?.cancel(); playing = false }
                    }
                }
            }
            .onDisappear { task?.cancel() }
        }
    }

    private func play(_ points: [CoordinateValue]) {
        guard !points.isEmpty else { return }
        task?.cancel()
        playing = true
        task = Task {
            for point in points {
                if Task.isCancelled { break }
                location.select(point)
                try? await Task.sleep(for: .seconds(2))
            }
            playing = false
        }
    }
}
