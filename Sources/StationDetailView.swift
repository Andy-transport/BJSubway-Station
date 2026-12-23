import SwiftUI
import UIKit

struct StationDetailView: View {
    @EnvironmentObject var store: SubwayStore
    let name: String

    @State private var autoDayType: DayType = DayType.auto()
    @State private var manualDayType: DayType? = nil

    private var dayType: DayType {
        manualDayType ?? autoDayType
    }

    private var timetableKey: String? {
        if store.timetable[name] != nil { return name }
        if let station22 = store.line22.station(named: name) {
            for alias in station22.aliases where store.timetable[alias] != nil {
                return alias
            }
        }
        if name == "北运河东", store.timetable["北运河东"] != nil {
            return "北运河东"
        }
        return nil
    }

    private var line22Station: Line22Station? {
        store.line22.station(named: name)
    }

    private var headerLines: [LineInfo] {
        var keys = store.stationLineKeys[name] ?? []
        if line22Station != nil && keys.contains("22") == false {
            keys.insert("22", at: 0)
        }
        return keys.compactMap { store.lineByKey[$0] }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                headerCard

                if timetableKey != nil {
                    dayTypePicker
                    timetableSections
                } else {
                    noTimetableCard
                }

                if let station22 = line22Station {
                    Line22StationSection(station: station22, titleName: name)
                }

                Text("时刻表为离线内置数据，仅供参考，请以车站现场公告为准。")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(name)
                .font(.largeTitle.bold())
            if !headerLines.isEmpty {
                HStack(spacing: 6) {
                    ForEach(headerLines) { line in
                        LineBadgeFromInfo(line: line)
                    }
                }
            }
            if let key = timetableKey, key != name {
                Text("时刻表对应车站：\(key)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }

    private var dayTypePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker(
                "时刻表类型",
                selection: Binding(
                    get: { dayType },
                    set: { manualDayType = $0 }
                )
            ) {
                ForEach(DayType.allCases) { type in
                    Text(type.title).tag(type)
                }
            }
            .pickerStyle(.segmented)

            Text(manualDayType == nil
                 ? "已根据今天自动选择「\(dayType.title)」时刻表，可手动切换"
                 : "已手动切换为「\(dayType.title)」时刻表")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }

    @ViewBuilder private var timetableSections: some View {
        if let key = timetableKey, let linesDict = store.timetable[key] {
            let orderedKeys = linesDict.keys.sorted { a, b in
                store.lineOrder(for: a) < store.lineOrder(for: b)
            }
            ForEach(orderedKeys, id: \.self) { lineKey in
                if let directions = linesDict[lineKey] {
                    TimetableLineCard(
                        line: store.lineByKey[lineKey],
                        lineKey: lineKey,
                        directions: directions,
                        dayType: dayType,
                        stationName: key
                    )
                }
            }
        }
    }

    private var noTimetableCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("暂无逐站时刻表", systemImage: "clock")
                .font(.headline)
            Text("该站暂未收录离线全日时刻表。若属于 22 号线，可在下方查看站体与出入口信息。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }
}

struct Line22StationSection: View {
    @EnvironmentObject var store: SubwayStore
    let station: Line22Station
    let titleName: String

    private var overlays: [MapOverlay] {
        station.polygons.map {
            MapOverlay(
                id: $0.id,
                coordinates: $0.coordinates,
                strokeHex: $0.strokeHex,
                fillHex: $0.fillHex
            )
        }
    }

    private var pins: [MapPin] {
        station.exits.map {
            MapPin(
                id: $0.id,
                latitude: $0.latitude,
                longitude: $0.longitude,
                label: $0.ref,
                colorHex: "#B58500"
            )
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("22号线站体与出入口")
                    .font(.headline)
                Spacer(minLength: 4)
                ForEach(station.lineTags) { tag in
                    LineBadgeView(badge: tag.label, colorHex: tag.colorHex, compact: true)
                }
            }

            if station.name == "副中心站" {
                Text("含副中心站、北运河东（6号线）及 M101 换乘通廊自绘轮廓")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !overlays.isEmpty {
                SubwayMapView(overlays: overlays, pins: pins, showsPinText: true)
                    .frame(height: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color(uiColor: .separator).opacity(0.4), lineWidth: 0.5)
                    )
            }

            Text("站体轮廓 \(station.polygons.count) 个 · 出入口 \(station.exits.count) 个 · 直梯 \(station.elevatorCount) 个")
                .font(.caption)
                .foregroundStyle(.secondary)

            if station.exits.isEmpty {
                Text("OSM 数据中暂无该站出入口记录。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 8) {
                    ForEach(station.exits) { exit in
                        ExitRow(exit: exit)
                    }
                }
            }

            Text("站体与出入口数据：© OpenStreetMap contributors（自绘 GeoJSON 叠加于 MapKit，不缓存底图）")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }
}

struct ExitRow: View {
    let exit: Line22Exit

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(exit.ref)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(Color(hex: "#7A4752"))
                .frame(minWidth: 30)
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(Color(hex: "#F4C1CA").opacity(0.45))
                .clipShape(Capsule())

            VStack(alignment: .leading, spacing: 4) {
                Text(exit.note.isEmpty ? "出入口 \(exit.ref)" : exit.note)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    if exit.elevator {
                        Label("直梯", systemImage: "arrow.up.arrow.down")
                            .font(.caption2)
                            .foregroundStyle(Color.teal)
                    }
                    if exit.wheelchair {
                        Label("无障碍", systemImage: "figure.roll")
                            .font(.caption2)
                            .foregroundStyle(Color.blue)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(uiColor: .tertiarySystemGroupedBackground))
        )
    }
}
