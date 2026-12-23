import SwiftUI
import UIKit

struct TimetableLineCard: View {
    let line: LineInfo?
    let lineKey: String
    let directions: [String: DirectionTimes]
    let dayType: DayType
    let stationName: String

    private var lineColor: Color {
        Color(hex: line?.color ?? "#888888")
    }

    private var sortedDirectionKeys: [String] {
        directions.keys.sorted { a, b in
            let ra = directionRank(a)
            let rb = directionRank(b)
            if ra != rb { return ra < rb }
            return a < b
        }
    }

    private func directionRank(_ dir: String) -> Int {
        if dir == "内环" { return 0 }
        if dir == "外环" { return 1 }
        if let idx = line?.stations.firstIndex(of: dir) { return 10 + idx }
        return 500
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                if let line = line {
                    LineBadgeFromInfo(line: line)
                    Text(line.name)
                        .font(.headline)
                } else {
                    LineBadgeView(badge: lineKey, colorHex: "#888888")
                    Text("\(lineKey)号线")
                        .font(.headline)
                }
                Spacer()
                Text(dayType.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(sortedDirectionKeys, id: \.self) { dirKey in
                if let directionTimes = directions[dirKey] {
                    DirectionCard(
                        directionName: dirKey,
                        times: directionTimes,
                        dayType: dayType,
                        lineColor: lineColor,
                        isLoop: line?.loop ?? false
                    )
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }
}

struct DirectionCard: View {
    let directionName: String
    let times: DirectionTimes
    let dayType: DayType
    let lineColor: Color
    let isLoop: Bool

    private var schedule: [Int] { times.times(dayType) }

    private var heading: String {
        isLoop ? directionName : "往 \(directionName)"
    }

    private var firstTrainText: String {
        if let first = times.firstTrain(dayType) { return formatMinutes(first) }
        return "--:--"
    }

    private var lastTrainText: String {
        if let last = times.lastTrain(dayType) { return formatMinutes(last) }
        return "--:--"
    }

    private var earlyTrains: [Int] { times.afterMidnight(dayType) }

    private func earlyNote(_ early: [Int]) -> String {
        let shown = early.prefix(6).map { formatMinutes($0) }.joined(separator: "、")
        if early.count > 6 {
            return "跨午夜班次：\(shown) 等 \(early.count) 班"
        }
        return "跨午夜班次：\(shown)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: isLoop ? "arrow.triangle.2.circlepath" : "arrow.right.circle.fill")
                    .foregroundStyle(lineColor)
                Text(heading)
                    .font(.headline)
                Spacer()
                Text("\(schedule.count) 班")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if schedule.isEmpty {
                Text("该方向暂无时刻表数据")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 8) {
                    InfoPill(title: "首班车", value: firstTrainText, tint: lineColor)
                    InfoPill(title: "末班车", value: lastTrainText, tint: Color.primary)
                }

                if !earlyTrains.isEmpty {
                    Text(earlyNote(earlyTrains))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                NextDepartureCard(times: times, dayType: dayType, lineColor: lineColor)
                FullTimetableSection(times: times, dayType: dayType, lineColor: lineColor)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(uiColor: .tertiarySystemGroupedBackground))
        )
    }
}

struct NextDepartureCard: View {
    let times: DirectionTimes
    let dayType: DayType
    let lineColor: Color

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let info = computeNextDeparture(times: times, day: dayType, now: context.date)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("下一班车")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(info.map { formatMinutes($0.minute) } ?? "--:--")
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(lineColor)
                            if let info = info, info.isNextDay {
                                Text("下一日")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Spacer(minLength: 4)

                    if let info = info {
                        Text(countdownText(from: context.date, to: info.date))
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(lineColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(lineColor.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }

                if let info = info {
                    let tags = annotationTags(info)
                    if !tags.isEmpty {
                        FlowLayout(spacing: 4) {
                            ForEach(Array(tags.enumerated()), id: \.offset) { _, tag in
                                Text(tag)
                                    .font(.caption2)
                                    .foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(Color(uiColor: .systemBackground).opacity(0.72))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(lineColor.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(lineColor.opacity(0.25), lineWidth: 1)
            )
        }
    }

    private func countdownText(from now: Date, to target: Date) -> String {
        let remaining = max(0, Int(target.timeIntervalSince(now)))
        if remaining <= 1 { return "即将发车" }
        let h = remaining / 3600
        let m = (remaining % 3600) / 60
        let s = remaining % 60
        if h > 0 { return "还有 \(h) 时 \(m) 分 \(s) 秒" }
        if m > 0 { return "还有 \(m) 分 \(s) 秒" }
        return "还有 \(s) 秒"
    }

    private func annotationTags(_ info: NextDeparture) -> [String] {
        var tags: [String] = []
        if info.isShortTurn {
            if let t = info.terminus, !t.isEmpty {
                tags.append("区间车 · 终点 \(t)")
            } else {
                tags.append("区间车")
            }
        } else if let t = info.terminus, !t.isEmpty {
            tags.append("终点 \(t)")
        }
        if let o = info.origin, !o.isEmpty {
            tags.append(o)
        }
        if let e = info.express, !e.isEmpty {
            tags.append(e)
        }
        if let d = info.dwell, !d.isEmpty {
            tags.append(d)
        }
        return tags
    }
}

struct HourGroup: Identifiable {
    let hour: Int
    let minutes: [Int]
    var id: Int { hour }
}

struct FullTimetableSection: View {
    let times: DirectionTimes
    let dayType: DayType
    let lineColor: Color

    private var schedule: [Int] { times.times(dayType) }

    private var hours: [HourGroup] {
        let grouped = Dictionary(grouping: schedule, by: { $0 / 60 })
        return grouped.keys.sorted().map { HourGroup(hour: $0, minutes: grouped[$0] ?? []) }
    }

    private var shortSet: Set<Int> { times.shortSet(dayType) }
    private var terminusMap: [String: String] { times.terminusMap(dayType) }
    private var shortLegend: [LegendItem] { times.legend(dayType) }
    private var originLegend: [LegendItem] { times.originLegend(dayType) }
    private var expressLegend: [LegendItem] { times.expressLegend() }
    private var dwellLegend: [LegendItem] { times.dwellLegend() }

    private func shortColor(for minute: Int) -> Color {
        guard shortSet.contains(minute) else { return lineColor }
        if let terminus = terminusMap[String(minute)],
           let item = shortLegend.first(where: { $0.t == terminus }) {
            return Color(hex: item.c)
        }
        return Color.orange
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let next = computeNextDeparture(times: times, day: dayType, now: context.date)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("完整发车时刻表")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("按小时 · 分钟")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                ForEach(hours) { group in
                    HStack(alignment: .top, spacing: 8) {
                        Text(String(format: "%02d", group.hour))
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(lineColor)
                            .frame(width: 24, alignment: .leading)
                            .padding(.top, 4)

                        FlowLayout(spacing: 4) {
                            ForEach(Array(group.minutes.enumerated()), id: \.offset) { _, minute in
                                MinuteChipView(
                                    minute: minute,
                                    isNext: next.map { $0.minute == minute } ?? false,
                                    isShort: shortSet.contains(minute),
                                    shortColor: shortColor(for: minute),
                                    lineColor: lineColor
                                )
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                if !shortLegend.isEmpty {
                    legendBlock(title: "图例（区间车 / 终点）", items: shortLegend)
                }
                if !originLegend.isEmpty {
                    legendBlock(title: "始发站", items: originLegend)
                }
                if !expressLegend.isEmpty {
                    legendBlock(title: "通过不停车", items: expressLegend)
                }
                if !dwellLegend.isEmpty {
                    legendBlock(title: "停靠时间", items: dwellLegend)
                }
            }
        }
    }

    private func legendBlock(title: String, items: [LegendItem]) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .top, spacing: 5) {
                    Circle()
                        .fill(Color(hex: item.c))
                        .frame(width: 8, height: 8)
                        .padding(.top, 3)
                    Text(item.role == "terminus" ? "区间车终点：\(item.t)" : item.t)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.top, 2)
    }
}

struct MinuteChipView: View {
    let minute: Int
    let isNext: Bool
    let isShort: Bool
    let shortColor: Color
    let lineColor: Color

    var body: some View {
        Text(String(format: "%02d", minute % 60))
            .font(.system(size: 11, weight: isNext ? .bold : .medium, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(isNext ? Color.white : Color.primary)
            .frame(width: 24, height: 21)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .stroke(borderColor, lineWidth: isNext ? 0 : (isShort ? 1 : 0.5))
            )
    }

    private var background: Color {
        if isNext { return lineColor }
        if isShort { return shortColor.opacity(0.30) }
        return Color(uiColor: .systemFill)
    }

    private var borderColor: Color {
        if isShort { return shortColor }
        return Color(uiColor: .separator).opacity(0.35)
    }
}
