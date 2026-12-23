import Foundation
import CoreLocation
import SwiftUI

// MARK: - Day type

enum DayType: String, CaseIterable, Identifiable {
    case weekday
    case weekend

    var id: String { rawValue }

    var title: String {
        switch self {
        case .weekday: return "工作日"
        case .weekend: return "双休日"
        }
    }

    static func auto(for date: Date = Date(), calendar: Calendar = .current) -> DayType {
        let weekday = calendar.component(.weekday, from: date)
        // Gregorian: 1 = Sunday, 7 = Saturday
        return (weekday == 1 || weekday == 7) ? .weekend : .weekday
    }
}

// MARK: - Timetable JSON models (bj-full.json)

struct LegendItem: Codable, Hashable, Identifiable {
    let c: String
    let t: String
    let shape: String?
    let role: String?

    var id: String { "\(c)|\(t)|\(shape ?? "")|\(role ?? "")" }
}

/// One direction's complete timetable for a station on a line.
/// Keys mirror `bj-full.json` exactly:
/// w/e = weekday/weekend departure minutes;
/// sw/se = short-turn departures; tw/te = short-turn terminus by minute;
/// ow/oe = origin station by minute; xw = express/not-stop notes by minute;
/// dw = dwell notes by minute; lg/lgw/lge = legends; xl/dl/ol = legends.
struct DirectionTimes: Codable {
    let w: [Int]
    let e: [Int]
    let sw: [Int]?
    let se: [Int]?
    let tw: [String: String]?
    let te: [String: String]?
    let ow: [String: String]?
    let oe: [String: String]?
    let xw: [String: String]?
    let xl: [LegendItem]?
    let dw: [String: String]?
    let dl: [LegendItem]?
    let lg: [LegendItem]?
    let lgw: [LegendItem]?
    let lge: [LegendItem]?
    let olw: [LegendItem]?
    let ole: [LegendItem]?
    let ol: [LegendItem]?

    func times(_ day: DayType) -> [Int] { day == .weekday ? w : e }
    func shortSet(_ day: DayType) -> Set<Int> { Set((day == .weekday ? sw : se) ?? []) }
    func terminusMap(_ day: DayType) -> [String: String] { (day == .weekday ? tw : te) ?? [:] }
    func originMap(_ day: DayType) -> [String: String] { (day == .weekday ? ow : oe) ?? [:] }
    func expressMap(_ day: DayType) -> [String: String] { day == .weekday ? (xw ?? [:]) : [:] }
    func dwellMap(_ day: DayType) -> [String: String] { day == .weekday ? (dw ?? [:]) : [:] }

    func legend(_ day: DayType) -> [LegendItem] {
        if day == .weekday { return lgw ?? lg ?? [] }
        return lge ?? lg ?? []
    }

    func originLegend(_ day: DayType) -> [LegendItem] {
        if day == .weekday { return olw ?? ol ?? [] }
        return ole ?? ol ?? []
    }

    func expressLegend() -> [LegendItem] { xl ?? [] }
    func dwellLegend() -> [LegendItem] { dl ?? [] }

    /// Trains listed as 00:xx–01:xx at the head of the array are after-midnight
    /// departures belonging to the service day.
    func afterMidnight(_ day: DayType) -> [Int] {
        times(day).filter { $0 < 120 }
    }

    func firstTrain(_ day: DayType) -> Int? {
        let list = times(day)
        return list.first(where: { $0 >= 120 }) ?? list.first
    }

    func lastTrain(_ day: DayType) -> Int? {
        times(day).last
    }
}

func formatMinutes(_ m: Int) -> String {
    let v = ((m % 1440) + 1440) % 1440
    return String(format: "%02d:%02d", v / 60, v % 60)
}

// MARK: - Next departure

struct NextDeparture: Equatable {
    let minute: Int
    let date: Date
    let isNextDay: Bool
    let terminus: String?
    let origin: String?
    let express: String?
    let dwell: String?
    let isShortTurn: Bool
}

func computeNextDeparture(times: DirectionTimes, day: DayType, now: Date, calendar: Calendar = .current) -> NextDeparture? {
    let schedule = times.times(day)
    guard !schedule.isEmpty else { return nil }

    let startOfDay = calendar.startOfDay(for: now)
    var bestDate: Date?
    var bestMinute = 0
    var bestNextDay = false

    func consider(_ m: Int, addOneDay: Bool) {
        guard let d = calendar.date(byAdding: .minute, value: m + (addOneDay ? 1440 : 0), to: startOfDay) else { return }
        guard d > now else { return }
        if bestDate == nil || d < bestDate! {
            bestDate = d
            bestMinute = m
            bestNextDay = addOneDay
        }
    }

    for m in schedule {
        consider(m, addOneDay: false)
        if m < 120 {
            // After-midnight departure also occurs on the following calendar day.
            consider(m, addOneDay: true)
        }
    }

    if bestDate == nil, let first = schedule.first(where: { $0 >= 120 }) {
        consider(first, addOneDay: true)
    }

    guard let date = bestDate else { return nil }
    let key = String(bestMinute)
    return NextDeparture(
        minute: bestMinute,
        date: date,
        isNextDay: bestNextDay,
        terminus: times.terminusMap(day)[key],
        origin: times.originMap(day)[key],
        express: times.expressMap(day)[key],
        dwell: times.dwellMap(day)[key],
        isShortTurn: times.shortSet(day).contains(bestMinute)
    )
}

// MARK: - Lines catalog (lines.json)

struct LineInfo: Codable, Identifiable, Hashable {
    let key: String
    let name: String
    let badge: String
    let color: String
    let loop: Bool
    let kind: String
    let hasTimetable: Bool
    let stations: [String]

    var id: String { key }
}

struct LineCatalog: Codable {
    let lines: [LineInfo]
}

struct StationSearchItem: Identifiable, Hashable {
    let name: String
    let lineKeys: [String]
    var id: String { name }
}

// MARK: - Line 22 OSM GeoJSON models

struct GeoFeatureCollection: Decodable {
    let features: [GeoFeature]
}

struct GeoFeature: Decodable {
    let geometry: GeoGeometry
    let properties: GeoProperties
}

struct GeoProperties: Decodable {
    let name: String?
    let line: String?
    let station: String?
    let ref: String?
    let note: String?
    let elevator: String?
    let wheelchair: String?
    let stroke: String?
    let fill: String?
    let markerColor: String?

    enum CodingKeys: String, CodingKey {
        case name, line, station, ref, note, elevator, wheelchair, stroke, fill
        case markerColor = "marker-color"
    }
}

struct GeoGeometry: Decodable {
    let type: String
    let point: [Double]?
    let polygon: [[[Double]]]?

    enum CodingKeys: String, CodingKey {
        case type
        case coordinates
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(String.self, forKey: .type)
        if type == "Point" {
            point = try container.decode([Double].self, forKey: .coordinates)
            polygon = nil
        } else if type == "Polygon" {
            polygon = try container.decode([[[Double]]].self, forKey: .coordinates)
            point = nil
        } else {
            point = nil
            polygon = nil
        }
    }
}

struct Line22Polygon: Identifiable {
    let id: Int
    let station: String
    let title: String
    let lineLabel: String
    let strokeHex: String
    let fillHex: String
    let coordinates: [CLLocationCoordinate2D]
}

struct Line22Exit: Identifiable, Hashable {
    let id: String
    let station: String
    let ref: String
    let note: String
    let elevator: Bool
    let wheelchair: Bool
    let colorHex: String
    let latitude: Double
    let longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct Line22LineTag: Identifiable, Hashable {
    let id: String
    let label: String
    let colorHex: String
}

struct Line22Station: Identifiable {
    let id: String
    let name: String
    let order: Int
    let polygons: [Line22Polygon]
    let exits: [Line22Exit]
    let lineTags: [Line22LineTag]
    let aliases: [String]

    var exitCount: Int { exits.count }
    var elevatorCount: Int { exits.filter { $0.elevator }.count }
}

struct Line22Data {
    let stations: [Line22Station]
    let allPolygons: [Line22Polygon]
    let allExits: [Line22Exit]

    static let empty = Line22Data(stations: [], allPolygons: [], allExits: [])

    func station(named name: String) -> Line22Station? {
        stations.first { $0.name == name || $0.aliases.contains(name) }
    }
}

enum Line22Parser {
    /// Geographic order (west → east) of the 17 Line 22 stations.
    static let stationOrder: [String] = [
        "红庙", "慈云寺", "甘露园", "定福庄", "管庄", "永顺", "运河商务区",
        "芙蓉西路", "副中心站", "潞源", "潞源东", "燕郊", "神威大街",
        "潮白大街", "高楼", "农业创新港", "平谷"
    ]

    static let stationAliases: [String: [String]] = [
        "副中心站": ["北运河东"]
    ]

    static func parse(data: Data) throws -> Line22Data {
        let collection = try JSONDecoder().decode(GeoFeatureCollection.self, from: data)

        var polygonsByStation: [String: [Line22Polygon]] = [:]
        var exitsByStation: [String: [Line22Exit]] = [:]
        var allPolygons: [Line22Polygon] = []
        var allExits: [Line22Exit] = []
        var polygonID = 0

        for feature in collection.features {
            let props = feature.properties

            if feature.geometry.type == "Polygon", let rings = feature.geometry.polygon, let ring = rings.first {
                let fullName = props.name ?? ""
                let base = fullName.components(separatedBy: "（").first?.trimmingCharacters(in: .whitespaces) ?? fullName
                var stationName = base
                if base == "北运河东" || base.hasPrefix("副中心站—") {
                    stationName = "副中心站"
                }

                var coords: [CLLocationCoordinate2D] = ring.compactMap { pair -> CLLocationCoordinate2D? in
                    guard pair.count >= 2 else { return nil }
                    return CLLocationCoordinate2D(latitude: pair[1], longitude: pair[0])
                }
                if let first = coords.first, let last = coords.last,
                   first.latitude == last.latitude, first.longitude == last.longitude {
                    coords.removeLast()
                }
                guard coords.count >= 3 else { continue }

                let stroke = props.stroke ?? props.fill ?? "#888888"
                let fill = props.fill ?? stroke
                let polygon = Line22Polygon(
                    id: polygonID,
                    station: stationName,
                    title: fullName,
                    lineLabel: props.line ?? "",
                    strokeHex: stroke,
                    fillHex: fill,
                    coordinates: coords
                )
                polygonID += 1
                allPolygons.append(polygon)
                if stationOrder.contains(stationName) {
                    polygonsByStation[stationName, default: []].append(polygon)
                }
            } else if feature.geometry.type == "Point", let point = feature.geometry.point, point.count >= 2 {
                let station = props.station ?? ""
                let ref = props.ref ?? ""
                let exit = Line22Exit(
                    id: "\(station)-\(ref)-\(allExits.count)",
                    station: station,
                    ref: ref,
                    note: props.note ?? "",
                    elevator: props.elevator == "yes",
                    wheelchair: props.wheelchair == "yes",
                    colorHex: props.markerColor ?? "#F4C1CA",
                    latitude: point[1],
                    longitude: point[0]
                )
                allExits.append(exit)
                if stationOrder.contains(station) {
                    exitsByStation[station, default: []].append(exit)
                }
            }
        }

        var stations: [Line22Station] = []
        for (index, name) in stationOrder.enumerated() {
            let polygons = polygonsByStation[name] ?? []
            let exits = (exitsByStation[name] ?? []).sorted { a, b in
                a.ref.localizedStandardCompare(b.ref) == .orderedAscending
            }

            var tags: [Line22LineTag] = []
            var seenLabels = Set<String>()
            for polygon in polygons {
                let raw = polygon.lineLabel.isEmpty ? "22" : polygon.lineLabel
                if seenLabels.contains(raw) { continue }
                seenLabels.insert(raw)
                let label: String
                let colorHex: String
                switch raw {
                case "22":
                    label = "22"; colorHex = "#F4C1CA"
                case "14":
                    label = "14"; colorHex = "#CA9A8E"
                case "6":
                    label = "6"; colorHex = "#B58500"
                case "八通线":
                    label = "1"; colorHex = "#A4343A"
                case "M101":
                    label = "M101"; colorHex = "#8E9299"
                default:
                    label = raw; colorHex = polygon.strokeHex
                }
                tags.append(Line22LineTag(id: raw, label: label, colorHex: colorHex))
            }

            stations.append(Line22Station(
                id: name,
                name: name,
                order: index,
                polygons: polygons,
                exits: exits,
                lineTags: tags,
                aliases: stationAliases[name] ?? []
            ))
        }

        return Line22Data(stations: stations, allPolygons: allPolygons, allExits: allExits)
    }
}
