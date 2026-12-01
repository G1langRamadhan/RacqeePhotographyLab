import MapKit
import SwiftUI

/// MapKit state stays outside the image engine. Only the selected snapshot crosses into rendering.
@MainActor
final class MapSnapshotService {
    private var cached: CourtSnapshot?

    func snapshot(for court: OverlayCourt) async throws -> CourtSnapshot {
        if let cached, cached.court.latitude == court.latitude, cached.court.longitude == court.longitude {
            return CourtSnapshot(court: court, image: cached.image, marker: cached.marker)
        }
        let coordinate = CLLocationCoordinate2D(latitude: court.latitude, longitude: court.longitude)
        let options = MKMapSnapshotter.Options()
        options.region = MKCoordinateRegion(center: coordinate, latitudinalMeters: 820, longitudinalMeters: 1100)
        options.size = CGSize(width: 560, height: 440)
        options.traitCollection = UITraitCollection { traits in
            traits.userInterfaceStyle = .light
            traits.displayScale = 2
        }
        options.pointOfInterestFilter = .excludingAll
        options.showsBuildings = false
        let snapshotter = MKMapSnapshotter(options: options)
        let snapshot = try await snapshotter.start()
        try Task.checkCancellation()
        guard let image = snapshot.image.cgImage else { throw OverlayRenderError.canvas }
        let point = snapshot.point(for: coordinate)
        let result = CourtSnapshot(court: court, image: image,
                                   marker: CGPoint(x: point.x / snapshot.image.size.width, y: point.y / snapshot.image.size.height))
        cached = result
        return result
    }
}

struct CourtSelectionView: View {
    let confirm: (OverlayCourt) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var name = ""
    @State private var results: [MKMapItem] = []
    @State private var position: MapCameraPosition = .automatic
    @State private var center: CLLocationCoordinate2D?
    @State private var selected: CLLocationCoordinate2D?
    @State private var isSearching = false
    @State private var error: String?
    @State private var searchTask: Task<Void, Never>?

    init(court: OverlayCourt?, confirm: @escaping (OverlayCourt) -> Void) {
        self.confirm = confirm
        if let court {
            let coordinate = CLLocationCoordinate2D(latitude: court.latitude, longitude: court.longitude)
            _name = State(initialValue: court.name)
            _center = State(initialValue: coordinate)
            _selected = State(initialValue: coordinate)
            _position = State(initialValue: .region(Self.region(around: coordinate)))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Court or city", text: $query)
                        .submitLabel(.search)
                        .onSubmit { search() }
                    Button("Search Apple Maps", action: search)
                        .disabled(isSearching || query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if isSearching { ProgressView("Searching…") }
                    if let error { Text(error).foregroundStyle(.secondary) }
                    ForEach(Array(results.enumerated()), id: \.offset) { _, item in
                        Button {
                            choose(item)
                        } label: {
                            VStack(alignment: .leading) {
                                Text(item.name ?? "Unnamed location")
                                if let city = item.placemark.locality { Text(city).font(.caption).foregroundStyle(.secondary) }
                            }
                        }
                    }
                }

                Section("Court location") {
                    MapReader { proxy in
                        Map(position: $position) {
                            if let selected { Marker(name.isEmpty ? "Selected court" : name, coordinate: selected) }
                        }
                        .onMapCameraChange(frequency: .onEnd) { update in center = update.region.center }
                        .onTapGesture { point in
                            if let coordinate = proxy.convert(point, from: .local) { selected = coordinate }
                        }
                        .frame(height: 244)
                    }
                    Button("Use map center") { selected = center }.disabled(center == nil)
                    TextField("Court name (optional)", text: $name)
                    Text("Choose a public court or another location you want visible in the image.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Select Court")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm") {
                        if let selected {
                            confirm(OverlayCourt(name: String(name.prefix(70)), latitude: selected.latitude, longitude: selected.longitude))
                            dismiss()
                        }
                    }
                    .disabled(selected == nil)
                }
            }
        }
        .onDisappear { searchTask?.cancel() }
    }

    private func choose(_ item: MKMapItem) {
        let coordinate = item.placemark.coordinate
        selected = coordinate
        center = coordinate
        name = item.name ?? ""
        position = .region(Self.region(around: coordinate))
    }

    private func search() {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return }
        searchTask?.cancel()
        isSearching = true
        error = nil
        results = []
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = term
        if let selected { request.region = MKCoordinateRegion(center: selected, latitudinalMeters: 25000, longitudinalMeters: 25000) }
        searchTask = Task {
            defer { if !Task.isCancelled { isSearching = false } }
            do {
                let reply = try await MKLocalSearch(request: request).start()
                try Task.checkCancellation()
                results = Array(reply.mapItems.prefix(8))
                if results.isEmpty { error = "No matching courts or locations." }
            } catch {
                if !Task.isCancelled { self.error = "Search is unavailable. Check your connection or choose a point on the map." }
            }
        }
    }

    private static func region(around coordinate: CLLocationCoordinate2D) -> MKCoordinateRegion {
        MKCoordinateRegion(center: coordinate, latitudinalMeters: 900, longitudinalMeters: 900)
    }
}
