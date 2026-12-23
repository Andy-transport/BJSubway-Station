import SwiftUI
import UIKit

struct Line22TabView: View {
    @EnvironmentObject var store: SubwayStore

    var body: some View {
        NavigationStack {
            List {
                if store.line22.stations.isEmpty {
                    Section {
                        Text("正在加载 22 号线数据…")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section {
                        SubwayMapView(
                            overlays: store.line22.allPolygons.map {
                                MapOverlay(
                                    id: $0.id,
                                    coordinates: $0.coordinates,
                                    strokeHex: $0.strokeHex,
                                    fillHex: $0.fillHex
                                )
                            },
                            pins: store.line22.stations.map { stationPin($0) },
                            showsPinText: true
                        )
                        .frame(height: 230)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                    } header: {
                        Text("22号线 / 平谷线 · \(store.line22.stations.count) 座车站（OSM 自绘站体）")
                    }

                    Section {
                        ForEach(store.line22.stations) { station in
                            NavigationLink {
                                StationDetailView(name: station.name)
                            } label: {
                                Line22StationRow(station: station)
                            }
                        }
                    } header: {
                        Text("车站列表")
                    } footer: {
                        Text("站体与出入口轮廓来自 © OpenStreetMap contributors（ODbL）；底图由系统 MapKit 提供，仅叠加自绘 GeoJSON，不缓存底图数据。")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("22号线")
        }
    }

    private func stationPin(_ station: Line22Station) -> MapPin {
        var lat = 0.0
        var lon = 0.0
        var count = 0.0
        for polygon in station.polygons {
            for coordinate in polygon.coordinates {
                lat += coordinate.latitude
                lon += coordinate.longitude
                count += 1
            }
        }
        if count == 0 {
            return MapPin(id: station.name, latitude: 39.91, longitude: 116.65, label: station.name, colorHex: "#F4C1CA")
        }
        return MapPin(id: station.name, latitude: lat / count, longitude: lon / count, label: station.name, colorHex: "#F4C1CA")
    }
}

struct Line22StationRow: View {
    let station: Line22Station

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(station.name)
                .font(.headline)

            HStack(spacing: 6) {
                ForEach(station.lineTags) { tag in
                    LineBadgeView(badge: tag.label, colorHex: tag.colorHex, compact: true)
                }

                if station.exitCount > 0 {
                    Text("\(station.exitCount) 个出入口")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("暂无出入口数据")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if station.elevatorCount > 0 {
                    Text("· 直梯 \(station.elevatorCount)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}
