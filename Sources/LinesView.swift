import SwiftUI
import UIKit

struct LinesTabView: View {
    @EnvironmentObject var store: SubwayStore

    var body: some View {
        NavigationStack {
            List {
                if let error = store.loadError {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(.red)
                    }
                }
                Section {
                    ForEach(store.lines) { line in
                        NavigationLink {
                            LineDetailView(lineKey: line.key)
                        } label: {
                            LineRowView(line: line)
                        }
                    }
                } header: {
                    Text("共 \(store.lines.count) 条线路 · \(store.searchItems.count) 座车站")
                } footer: {
                    Text("时刻表为离线内置数据；22 号线站体与出入口来自 OpenStreetMap。")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("北京地铁线路")
        }
    }
}

struct LineRowView: View {
    let line: LineInfo

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(Color(hex: line.color))
                .frame(width: 6, height: 38)

            LineBadgeView(badge: line.badge, colorHex: line.color)

            VStack(alignment: .leading, spacing: 2) {
                Text(line.name)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if !line.hasTimetable {
                Text(line.kind == "line22" ? "站体" : "无时刻表")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color(uiColor: .tertiarySystemFill))
                    .clipShape(Capsule())
            }
        }
        .padding(.vertical, 2)
    }

    private var subtitle: String {
        if line.loop {
            return "环线 · \(line.stations.count) 站"
        }
        if let first = line.stations.first, let last = line.stations.last {
            return "\(line.stations.count) 站 · \(first) ↔ \(last)"
        }
        return "\(line.stations.count) 站"
    }
}

struct LineDetailView: View {
    @EnvironmentObject var store: SubwayStore
    let lineKey: String

    var body: some View {
        Group {
            if let line = store.lineByKey[lineKey] {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        headerCard(line)

                        ForEach(Array(line.stations.enumerated()), id: \.offset) { index, station in
                            NavigationLink {
                                StationDetailView(name: station)
                            } label: {
                                LineStationRow(
                                    index: index,
                                    total: line.stations.count,
                                    name: station,
                                    line: line
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 12)
                }
                .background(Color(uiColor: .systemGroupedBackground))
                .navigationTitle(line.name)
                .navigationBarTitleDisplayMode(.inline)
            } else {
                Text("未找到线路数据")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func headerCard(_ line: LineInfo) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                LineBadgeView(badge: line.badge, colorHex: line.color)
                Text(line.name)
                    .font(.title2.bold())
            }
            Text(line.loop ? "环线 · 共 \(line.stations.count) 站" : "共 \(line.stations.count) 站")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !line.hasTimetable {
                Text(line.kind == "line22" ? "22 号线部分车站暂无逐站时刻表，可查看站体与出入口" : "该线路暂未收录逐站时刻表")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(hex: line.color).opacity(0.14))
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }
}

struct LineStationRow: View {
    @EnvironmentObject var store: SubwayStore
    let index: Int
    let total: Int
    let name: String
    let line: LineInfo

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            ZStack {
                Rectangle()
                    .fill(Color(hex: line.color).opacity(0.30))
                    .frame(width: 4, height: 46)
                Circle()
                    .fill(Color(hex: line.color))
                    .frame(width: 11, height: 11)
                    .overlay(Circle().stroke(Color(uiColor: .systemBackground), lineWidth: 2))
            }
            .frame(width: 16)

            Text("\(index + 1)")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 24, alignment: .trailing)

            Text(name)
                .font(.body)
                .lineLimit(1)

            Spacer(minLength: 4)

            let others = store.linesForStation(name).filter { $0.key != line.key }
            if !others.isEmpty {
                HStack(spacing: 3) {
                    ForEach(Array(others.prefix(4))) { other in
                        LineBadgeFromInfo(line: other, compact: true)
                    }
                }
            }

            Image(systemName: "chevron.right")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }
}
