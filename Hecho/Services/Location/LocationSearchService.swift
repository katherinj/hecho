import Foundation
import MapKit
import Observation

/// Place search with autocomplete, powered by MapKit (no location permission required).
@MainActor
@Observable
final class LocationSearchService: NSObject, MKLocalSearchCompleterDelegate {
    struct Place: Equatable, Sendable {
        var name: String
        var latitude: Double
        var longitude: Double
    }

    var query = "" {
        didSet { completer.queryFragment = query }
    }
    private(set) var results: [MKLocalSearchCompletion] = []
    private(set) var isResolving = false

    private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]
    }

    func resolve(_ completion: MKLocalSearchCompletion) async throws -> Place {
        isResolving = true
        defer { isResolving = false }
        let response = try await MKLocalSearch(request: MKLocalSearch.Request(completion: completion)).start()
        guard let item = response.mapItems.first else { throw RepositoryError.notFound }
        let coordinate = item.placemark.coordinate
        let name = [completion.title, completion.subtitle].filter { !$0.isEmpty }.first ?? item.name ?? "Pinned place"
        return Place(name: name, latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        let results = Array(completer.results.prefix(6))
        Task { @MainActor in self.results = results }
    }

    nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        Task { @MainActor in self.results = [] }
    }
}
