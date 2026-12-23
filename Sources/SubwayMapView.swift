import SwiftUI
import MapKit
import UIKit

struct MapOverlay: Identifiable {
    let id: Int
    let coordinates: [CLLocationCoordinate2D]
    let strokeHex: String
    let fillHex: String
}

struct MapPin: Identifiable {
    let id: String
    let latitude: Double
    let longitude: Double
    let label: String
    let colorHex: String

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct SubwayMapView: View {
    let overlays: [MapOverlay]
    let pins: [MapPin]
    var showsPinText: Bool = true

    private var region: MKCoordinateRegion {
        var minLat = 90.0
        var maxLat = -90.0
        var minLon = 180.0
        var maxLon = -180.0
        var found = false

        for overlay in overlays {
            for coordinate in overlay.coordinates {
                found = true
                minLat = min(minLat, coordinate.latitude)
                maxLat = max(maxLat, coordinate.latitude)
                minLon = min(minLon, coordinate.longitude)
                maxLon = max(maxLon, coordinate.longitude)
            }
        }
        for pin in pins {
            found = true
            minLat = min(minLat, pin.latitude)
            maxLat = max(maxLat, pin.latitude)
            minLon = min(minLon, pin.longitude)
            maxLon = max(maxLon, pin.longitude)
        }

        if !found {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 39.92, longitude: 116.65),
                span: MKCoordinateSpan(latitudeDelta: 0.06, longitudeDelta: 0.06)
            )
        }

        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2)
        let latDelta = max((maxLat - minLat) * 1.35, 0.005)
        let lonDelta = max((maxLon - minLon) * 1.35, 0.005)
        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: latDelta, longitudeDelta: lonDelta)
        )
    }

    var body: some View {
        Map(initialPosition: .region(region), interactionModes: [.pan, .zoom]) {
            ForEach(overlays) { overlay in
                MapPolygon(coordinates: overlay.coordinates)
                    .foregroundStyle(Color(hex: overlay.fillHex).opacity(0.35))
                    .stroke(Color(hex: overlay.strokeHex), lineWidth: 2)
            }

            ForEach(pins) { pin in
                Annotation(pin.label, coordinate: pin.coordinate, anchor: .center) {
                    if showsPinText {
                        Text(pin.label)
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(Color.primary)
                            .lineLimit(1)
                            .padding(.horizontal, 3)
                            .padding(.vertical, 1)
                            .background(Color(uiColor: .systemBackground).opacity(0.84))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Color(hex: pin.colorHex), lineWidth: 1))
                    } else {
                        Circle()
                            .fill(Color(hex: pin.colorHex))
                            .frame(width: 9, height: 9)
                            .overlay(Circle().stroke(Color.white, lineWidth: 1))
                    }
                }
            }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
    }
}
