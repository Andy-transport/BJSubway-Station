import SwiftUI
import UIKit

struct SearchTabView: View {
    @EnvironmentObject var store: SubwayStore
    @State private var query = ""

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var results: [StationSearchItem] {
        store.search(query)
    }

    var body: some View {
        NavigationStack {
            List {
                if !trimmedQuery.isEmpty && results.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("没有找到匹配的车站或线路", systemImage: "magnifyingglass")
                                .font(.headline)
                            Text("可以尝试输入站名（如「国贸」）或线路名（如「10号线」「22」）。")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 8)
                    }
                } else {
                    Section {
                        ForEach(results) { item in
                            NavigationLink {
                                StationDetailView(name: item.name)
                            } label: {
                                HStack(spacing: 8) {
                                    Text(item.name)
                                        .font(.body)
                                        .lineLimit(1)
                                    Spacer(minLength: 4)
                                    LineBadgesRow(lineKeys: item.lineKeys)
                                }
                            }
                        }
                    } header: {
                        Text(trimmedQuery.isEmpty ? "全部车站 \(results.count) 座" : "找到 \(results.count) 座车站")
                    } footer: {
                        if trimmedQuery.isEmpty {
                            Text("输入站名或线路名即可实时筛选，支持换乘站多线徽标。")
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("搜索")
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "站名或线路名"
            )
        }
    }
}
