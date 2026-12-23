# 北京地铁站点（BJSubway-Station）

纯原生 **SwiftUI（iOS 17+，零 WebView）** 的北京地铁站点与全日时刻表查询 App。离线内置 405 座车站逐站逐方向时刻表，并内置 22 号线（平谷线）17 座车站的 OSM 自绘站体与出入口数据。

## 首版功能

- **线路 Tab**：按官方线路色列出 29 条线路（含 22 号线、西郊线、亦庄 T1 等）与站数，点击查看线路车站顺序与换乘徽标。
- **搜索 Tab**：按站名或线路名实时搜索全部 439 座车站，支持换乘站多线徽标，点击直达车站详情。
- **22 号线 Tab**：17 座车站列表，MapKit 叠加 OSM 自绘站体轮廓，展示 70 个出入口（含 26 个直梯 / 无障碍标记与备注）。
- **车站详情**：
  - 按线路 → 方向分组展示完整时刻表，自动判断工作日 / 双休日并可手动切换；
  - 首班车 / 末班车、跨午夜班次提示；
  - 下一班车发车时间 + 实时倒计时（跨午夜兼容）；
  - 按小时分组的完整发车时刻表，下一班高亮，区间车 / 始发站 / 通过不停车 / 停靠时间图例标注；
  - 22 号线车站叠加展示站体轮廓地图与出入口清单。

## 数据来源

- `Resources/bj-full.json`：离线全日逐站时刻表（405 座车站，26 条线路，来自本地整理素材）。
- `Resources/lines.json`：线路名称、官方线路色、车站顺序与线路属性。
- `Resources/beijing_line22_17stations_full_osm.geojson`：22 号线 17 站站体与出入口，**© OpenStreetMap contributors**（ODbL 许可）。地图仅将自绘 GeoJSON 叠加在系统 MapKit 上展示，不缓存、不抄写任何底图数据。
- 时刻表仅供参考，请以车站现场公告为准。

## 图标说明

当前图标为临时蓝色标识，**仅限本地 / 个人测机使用**；正式上架 App Store 前须替换为原创图标。

## 本地构建

需要 macOS + Xcode（iOS 17 SDK 及以上）与 [XcodeGen](https://github.com/yonaskolb/XcodeGen)：

```bash
xcodegen generate
xcodebuild -project BJSubwayStation.xcodeproj -scheme BJSubwayStation \
  -configuration Release -sdk iphoneos -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
```

GitHub Actions 会在 `main` 分支推送或手动触发时自动编译未签名 `.ipa`（见 `.github/workflows/build-ipa.yml`）。
