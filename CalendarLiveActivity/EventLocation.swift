import EventKit
import UIKit

enum EventLocation {
    /// Opens the event's location in the default navigation app, which can be
    /// another app than Apple Maps in some regions.
    @MainActor
    static func open(_ event: EKEvent) async {
        for url in urls(for: event) where await UIApplication.shared.open(url) {
            return
        }
    }

    /// In order of preference.
    private static func urls(for event: EKEvent) -> [URL] {
        guard let location = event.location?.trimmingCharacters(in: .whitespacesAndNewlines),
              !location.isEmpty else {
            return []
        }
        // Online meetings often have their link as the location.
        if let url = URL(string: location), ["http", "https"].contains(url.scheme?.lowercased()) {
            return [url]
        }
        let address = location
            .components(separatedBy: .newlines)
            .joined(separator: ", ")
        return [
            url("geo-navigation:///place", query: "address", address),
            url("https://maps.apple.com/", query: "q", address),
        ].compactMap { $0 }
    }

    private static func url(_ base: String, query name: String, _ value: String) -> URL? {
        var components = URLComponents(string: base)
        components?.queryItems = [URLQueryItem(name: name, value: value)]
        return components?.url
    }
}
