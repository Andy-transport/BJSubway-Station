import Foundation
import Combine

final class SubwayStore: ObservableObject {
    @Published var timetable: [String: [String: [String: DirectionTimes]]] = [:]
    @Published var lines: [LineInfo] = []
    @Published var lineByKey: [String: LineInfo] = [:]
    @Published var stationLineKeys: [String: [String]] = [:]
    @Published var searchItems: [StationSearchItem] = []
    @Published var line22: Line22Data = .empty
    @Published var isLoaded = false
    @Published var loadError: String?

    private var didStart = false

    func loadIfNeeded() {
        if didStart { return }
        didStart = true

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                guard let timetableURL = Bundle.main.url(forResource: "bj-full", withExtension: "json") else {
                    throw NSError(domain: "BJSubwayStation", code: 1, userInfo: [NSLocalizedDescriptionKey: "缺少资源 bj-full.json"])
                }
                guard let linesURL = Bundle.main.url(forResource: "lines", withExtension: "json") else {
                    throw NSError(domain: "BJSubwayStation", code: 2, userInfo: [NSLocalizedDescriptionKey: "缺少资源 lines.json"])
                }
                guard let geoURL = Bundle.main.url(forResource: "beijing_line22_17stations_full_osm", withExtension: "geojson") else {
                    throw NSError(domain: "BJSubwayStation", code: 3, userInfo: [NSLocalizedDescriptionKey: "缺少资源 22 号线 GeoJSON"])
                }

                let timetableData = try Data(contentsOf: timetableURL)
                let linesData = try Data(contentsOf: linesURL)
                let geoData = try Data(contentsOf: geoURL)

                let decoder = JSONDecoder()
                let decodedTimetable = try decoder.decode([String: [String: [String: DirectionTimes]]].self, from: timetableData)
                let catalog = try decoder.decode(LineCatalog.self, from: linesData)
                let line22Data = try Line22Parser.parse(data: geoData)

                DispatchQueue.main.async {
                    self.timetable = decodedTimetable
                    self.applyCatalog(catalog.lines)
                    self.line22 = line22Data
                    self.isLoaded = true
                }
            } catch {
                DispatchQueue.main.async {
                    self.loadError = "加载离线数据失败：\(error.localizedDescription)"
                    self.isLoaded = true
                }
            }
        }
    }

    private func applyCatalog(_ catalogLines: [LineInfo]) {
        self.lines = catalogLines
        var byKey: [String: LineInfo] = [:]
        var stationMap: [String: [String]] = [:]
        var items: [StationSearchItem] = []
        var itemIndex: [String: Int] = [:]

        for line in catalogLines {
            byKey[line.key] = line
            for station in line.stations {
                if stationMap[station] == nil {
                    stationMap[station] = [line.key]
                } else if stationMap[station]!.contains(line.key) == false {
                    stationMap[station]!.append(line.key)
                }

                if let idx = itemIndex[station] {
                    if items[idx].lineKeys.contains(line.key) == false {
                        var keys = items[idx].lineKeys
                        keys.append(line.key)
                        items[idx] = StationSearchItem(name: station, lineKeys: keys)
                    }
                } else {
                    itemIndex[station] = items.count
                    items.append(StationSearchItem(name: station, lineKeys: [line.key]))
                }
            }
        }

        for station in timetable.keys.sorted() where stationMap[station] == nil {
            stationMap[station] = []
            items.append(StationSearchItem(name: station, lineKeys: []))
        }

        self.lineByKey = byKey
        self.stationLineKeys = stationMap
        self.searchItems = items
    }

    func lineOrder(for key: String) -> Int {
        lines.firstIndex(where: { $0.key == key }) ?? 999
    }

    func linesForStation(_ name: String) -> [LineInfo] {
        (stationLineKeys[name] ?? []).compactMap { lineByKey[$0] }
    }

    func line22Station(for name: String) -> Line22Station? {
        line22.station(named: name)
    }

    func search(_ raw: String) -> [StationSearchItem] {
        let q = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return searchItems }

        return searchItems.filter { item in
            if item.name.lowercased().contains(q) { return true }
            return item.lineKeys.contains { key in
                guard let line = lineByKey[key] else { return false }
                let lineName = line.name.lowercased()
                if lineName.hasPrefix(q) { return true }
                if q.hasSuffix("号线") == false && lineName.contains(q) { return true }
                if line.badge.lowercased() == q { return true }
                if key.lowercased() == q { return true }
                if q.count >= 2 && q.hasSuffix("号线") == false && key.lowercased().contains(q) { return true }
                return false
            }
        }
    }
}
