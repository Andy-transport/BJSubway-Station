import SwiftUI
import UIKit

@main
struct BJSubwayStationApp: App {
    @StateObject private var store = SubwayStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .task {
                    store.loadIfNeeded()
                }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: SubwayStore

    var body: some View {
        ZStack {
            TabView {
                LinesTabView()
                    .tabItem {
                        Label("线路", systemImage: "list.bullet")
                    }
                SearchTabView()
                    .tabItem {
                        Label("搜索", systemImage: "magnifyingglass")
                    }
                Line22TabView()
                    .tabItem {
                        Label("22号线", systemImage: "tram.fill")
                    }
            }
            .tint(Color(hex: "#A4343A"))

            if !store.isLoaded {
                loadingOverlay
            }
        }
    }

    private var loadingOverlay: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView()
                    .controlSize(.large)
                Text("正在加载离线时刻表…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("405 座车站 · 26 条线路时刻表")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}
