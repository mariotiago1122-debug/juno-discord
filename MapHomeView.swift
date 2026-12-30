import SwiftUI
import MapKit
import SwiftData
import UIKit

struct MapHomeView: View {
    @EnvironmentObject private var location: LocationService
    @Environment(\.modelContext) private var modelContext
    @State private var camera: MapCameraPosition = .automatic
    @State private var showingSearch = false
    @State private var showingCoordinateEditor = false
    @State private var showingSaved = false
    @State private var mapSelection: CLLocationCoordinate2D?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                MapReader { proxy in
                    Map(position: $camera) {
                        if let real = location.realLocation {
                            Annotation("You", coordinate: real.coordinate) {
                                Image(systemName: "location.fill")
                                    .font(.title2).foregroundStyle(.cyan)
                                    .padding(9).background(.black.opacity(0.8), in: Circle())
                            }
                        }
                        Annotation(location.isPreviewSessionActive ? "Juno preview" : "Selected",
                                   coordinate: CLLocationCoordinate2D(latitude: location.selectedCoordinate.latitude,
                                                                       longitude: location.selectedCoordinate.longitude)) {
                            Image(systemName: "scope")
                                .font(.title).foregroundStyle(.white)
                                .padding(10).background(.purple, in: Circle())
                        }
                    }
                    .mapControls { MapCompass(); MapScaleView(); MapUserLocationButton() }
                    .onTapGesture { point in
                        if let coordinate = proxy.convert(point, from: .local) {
                            location.select(CoordinateValue(latitude: coordinate.latitude, longitude: coordinate.longitude))
                        }
                    }
                }
                controlCard
            }
            .navigationTitle("JUNO GPS")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingSearch = true } label: { Image(systemName: "magnifyingglass") }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { showingCoordinateEditor = true } label: { Image(systemName: "location.north.line") }
                    Button { recenter() } label: { Image(systemName: "scope") }
                }
            }
            .sheet(isPresented: $showingSearch) { SearchView() }
            .sheet(isPresented: $showingCoordinateEditor) { CoordinateEditorView() }
            .alert("Save location", isPresented: $showingSaved) {
                Button("Save") {
                    let c = location.selectedCoordinate
                    modelContext.insert(SavedPlace(title: "Pinned location", latitude: c.latitude, longitude: c.longitude))
                }
                Button("Cancel", role: .cancel) {}
            } message: { Text(location.selectedCoordinate.formatted) }
            .onAppear { location.startUpdates() }
        }
    }

    private var controlCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SELECTED COORDINATES").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                    Text(location.selectedCoordinate.formatted).font(.system(.headline, design: .monospaced))
                }
                Spacer()
                Button { UIPasteboard.general.string = location.selectedCoordinate.formatted } label: {
                    Image(systemName: "doc.on.doc").padding(10).background(.white.opacity(0.1), in: Circle())
                }
                Button { showingSaved = true } label: {
                    Image(systemName: "bookmark").padding(10).background(.white.opacity(0.1), in: Circle())
                }
            }
            if let current = location.realLocation {
                Text("Real GPS  ±\(Int(max(0, current.horizontalAccuracy))) m  •  Alt \(Int(current.altitude)) m")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Real GPS: waiting for permission or signal").font(.caption).foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                Button {
                    location.isPreviewSessionActive ? location.stopPreview() : location.startPreview()
                } label: {
                    Label(location.isPreviewSessionActive ? "Stop preview" : "Preview here",
                          systemImage: location.isPreviewSessionActive ? "stop.fill" : "play.fill")
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(location.isPreviewSessionActive ? .white.opacity(0.16) : .white, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(location.isPreviewSessionActive ? .white : .black)
                }
                Button { location.requestPermission() } label: {
                    Image(systemName: "location.fill").frame(width: 48, height: 46)
                        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                }
            }
            Text(location.statusMessage).font(.caption2).foregroundStyle(.secondary)
        }
        .padding(16).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
        .padding()
    }

    private func recenter() {
        if let real = location.realLocation {
            camera = .region(MKCoordinateRegion(center: real.coordinate,
                                               span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)))
        } else {
            camera = .region(MKCoordinateRegion(center: CLLocationCoordinate2D(
                latitude: location.selectedCoordinate.latitude, longitude: location.selectedCoordinate.longitude),
                span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)))
        }
    }
}
