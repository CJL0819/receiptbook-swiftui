# 小票收纳（ReceiptBook SwiftUI）· 项目总览与技术架构

> 最后更新：2026-11-26 · 代码规模：54 个 Swift 文件（主 App 46 / Widget 1 / UI Tests 7），约 9,500 行代码

---

## 1. 产品定位与核心心智

**小票收纳**不是传统的纯记账本，而是一个**「记账 + 纪念票根收藏」一体化**的个人票据工具，核心设计原则是**金额可空（`amount: Double?`）**：

- **有金额（`isExpense`）**：计入**记账首页**与**统计页**，关注快速检索、分类/排序、支出趋势与单笔复盘。
- **金额留空（`isMemorabilia`）**：自动归入**收藏馆**（门票、车票、机票、演出票根、纪念小票等），只收藏不计入任何支出统计。
- **扩展方向**：结合票据上的地点与日期信息，向**旅行导图**延伸（目前处于静态示例原型阶段）。

---

## 2. 技术栈与工程配置

### 2.1 技术栈

| 维度 | 选型 | 说明 |
|---|---|---|
| 语言与 UI | Swift 5.9 + SwiftUI（iOS 17.0+） | 少量关键交互桥接 UIKit / SpriteKit |
| 状态管理 | Combine（`ObservableObject` / `@Published` / `@EnvironmentObject`） | `ReceiptStore.shared`、`AppState`、独立全局中心 `UndoBannerCenter` / `BurstCenter` |
| 扫描与 OCR | VisionKit（`VNDocumentCameraViewController`）+ Vision（`VNRecognizeTextRequest`） | 相机多页裁剪 + 本地规则提取金额/商家/日期/摘要 |
| 动画与特效 | SwiftUI `spring` / `Animatable` + SpriteKit（`SKScene`） | 列表删除粒子消散、统计归一化折线插值、编辑态摇摆 |
| 地图 | MapKit（SwiftUI `Map` / `MapPolyline` / `MapCameraPosition`） | 强依赖 iOS 17+，支持分天路线与相机飞行 |
| 定位 | CoreLocation（`CLLocationManager` + `CLGeocoder`） | 录入票据时一键获取地点名称 |
| 存储与备份 | 本地 JSON 索引 + JPEG 分页文件 + iCloud Drive / 文件 App（`UIDocumentPickerViewController`） | `.bak` 自动备份 + 损坏现场保留 |
| 桌面小组件 | WidgetKit + App Group（`group.com.receiptbook`） | 主 App 落盘即刷 `WidgetCenter.reloadAllTimelines()` |
| 工程与 CI | XcodeGen（`project.yml`）+ Makefile + GitHub Actions（`macos-15`） | push 到 `main` 自动产出未签名 IPA Artifact |

### 2.2 Targets 结构（`project.yml`）

| Target | 类型 | Bundle ID | 职责 |
|---|---|---|---|
| `ReceiptBook` | iOS App | `com.receiptbook` | 主应用，包含 `Sources/`、`Assets.xcassets`、启动屏与隐私清单，内嵌 `ReceiptWidget` |
| `ReceiptWidget` | App Extension | `com.receiptbook.widget` | 桌面小组件（`Widget/`），共享 App Group `group.com.receiptbook` |
| `ReceiptBookUITests` | UI Testing Bundle | `com.receiptbook.uitests` | 端到端交互自动化测试（`UITests/`，7 个测试文件） |

> **工程纪律**：`ReceiptBook.xcodeproj` 由 `project.yml` 通过 XcodeGen 生成（不提交到仓库）。在 `Sources/` 新增/删除文件或改动 `project.yml` 后，必须重新执行 `make gen`。

---

## 3. 目录与模块地图

### 3.1 仓库顶层结构

```text
receiptbook-swiftui/
├── Sources/                 # 主 App 源码（46 个 Swift 文件）
├── Widget/                  # WidgetKit 桌面小组件（1 个 Swift 文件 + Info.plist）
├── UITests/                 # XCTest UI 自动化测试（7 个 Swift 文件）
├── Resources/               # Info.plist（含 120Hz 解锁）、LaunchScreen、PrivacyInfo.xcprivacy
├── Assets.xcassets/         # AppIcon、LaunchLogo、LaunchBackground
├── Entitlements/            # App 与 Widget 的 App Group 权限配置
├── scripts/                 # sim-udid.sh（按名称精确解析模拟器 UDID）
├── docs/                    # 项目文档、模块文档、性能实验与截图
├── .github/workflows/       # build.yml（自动构建未签名 IPA）
├── project.yml              # XcodeGen 工程描述
└── Makefile                 # 本地开发命令封装
```

### 3.2 `Sources/` 功能模块划分

#### A. 应用壳与全局基础设施（8 个文件）
| 文件 | 职责 |
|---|---|
| `ReceiptBookApp.swift` | `@main` 入口，注入 `ReceiptStore.shared` 与 `AppState`，启动时调用 `SampleDataBootstrap.prepare()` |
| `RootView.swift` | 根容器：4 Tab `TabView`（隐藏系统 TabBar）+ 悬浮胶囊 TabBar + 全屏 SpriteKit 粒子层 + 顶层撤销横幅宿主 + 添加页 `fullScreenCover` |
| `AppState.swift` | 跨视图 UI 状态：`isSearching`、`subPageTokens`（令牌计数隐藏 TabBar）、`AddReceiptStyle` 枚举 |
| `FloatingTabBar.swift` | 悬浮胶囊 TabBar（记账 / 收藏 / `+` / 旅行 / 我的）、`FloatingTabMetrics` 与 `.hidesFloatingTabBar()` 令牌修饰器 |
| `UndoBanner.swift` | `UndoBannerCenter` 单例 + `UndoBannerHost` 独立订阅宿主 + 系统通知样式顶部撤销横幅（5s 环形倒计时 + 上滑关闭 + 点按撤销） |
| `Formatters.swift` | `Double.yuan` 千分位金额格式化（`¥12,345.67`） |
| `Haptics.swift` | 触觉反馈封装（`selection` / `swipeSnap` / `delete` / `undo` / `done`） |
| `FlowLayout.swift` | SwiftUI `Layout` 协议实现的流式换行布局（供类型/心情/标签胶囊复用） |

#### B. 数据模型与持久化（5 个文件）
| 文件 | 职责 |
|---|---|
| `Receipt.swift` | `ReceiptType`（7 种类型，rawValue 兼容历史数据）、`Mood`（5 种心情）、`Receipt` 容错 `Codable` 模型、`String.parsedTags` |
| `ReceiptStore.swift` | `ObservableObject` 单例存储：`receipts.json` + `.bak` + 损坏快照、`Receipts/<id>/pageN.jpg`、`NSCache` 图片/缩略图缓存、后台 ImageIO 异步降采样、删除快照与撤销恢复、基础统计聚合 |
| `WidgetBridge.swift` | 每次 `persist()` 后把本月支出、笔数、纪念收藏数写入 App Group `UserDefaults`，并触发 `WidgetCenter.reloadAllTimelines()` |
| `SampleDataBootstrap.swift` | 首次启动自动灌入示例数据（`didSeedSampleData` 标记防删光重生）、支持 `-seedSampleData` / `-seedLargeData` 调试参数及手动「恢复默认数据」 |
| `MockData.swift` | 示例数据集（覆盖本月每天、上月、近 11 个月、前两年与全部 7 种类型 + 纪念收藏）+ 现场 CoreGraphics 绘制逼真小票与低饱和纪念票根 + 2000 条压测数据生成 |

#### C. 记账首页与列表交互（7 个文件，详见 [modules/accounting-home.md](modules/accounting-home.md)）
| 文件 | 职责 |
|---|---|
| `ReceiptListView.swift` | 记账主列表 & 统计下钻子页面复用容器（7 种 `Filter`）、`ListCache` 缓存、80 条分页、搜索防抖、批量编辑、`ReceiptRow`、`ReceiptTypePill` |
| `ReceiptFilterBar.swift` | 顶部吸顶类型胶囊滚动条 + 排序菜单（`ReceiptSortOrder` 4 种排序），子页面退化为平铺排序栏 |
| `SwipeActionRow.swift` | 卡片式自定义左滑删除容器（方向锁、阻尼粘性拉伸、引用类型 `Metrics`、取消手势自愈吸附、`ImageRenderer` 快照触发粒子） |
| `DissolveBurst.swift` | `DissolveBurst` 数据结构 + `BurstCenter` 全局粒子播放队列 |
| `ParticleDissolve.swift` | SpriteKit 像素采样粒子消散动画（透明 `SKView` 宿主 + `DissolveScene`） |
| `JiggleEffect.swift` | 批量编辑态卡片 ±0.55° 异相轻微摇摆动效 |
| `ThumbnailImage.swift` | 异步缩略图组件（`body` 仅查内存缓存，未命中时后台 ImageIO 降采样，供列表与收藏馆复用） |

#### D. 统计页（2 个文件，详见 [modules/stats.md](modules/stats.md)）
| 文件 | 职责 |
|---|---|
| `StatsView.swift` | 统计主页面（日/月/年三维度切换、`StatsCache`、期间切换、日期/年月/年滚轮弹窗 `DatePickerSheet` + `MonthYearWheel`、下钻到 `ReceiptListView` 与 `ReceiptDetailView`） |
| `StatsComponents.swift` | 统计设计常量 `StatsStyle`、卡片修饰器 `.statsCard()`、分段开关、固定高度期间导航条、深色 Hero 卡 + 归一化可补间折线 `SparklinePath` / `AnimatableValues`、指标行、分类堆叠条与明细、趋势柱状图、每日明细行 |

#### E. 票据详情与录入/扫描/查看器（9 个文件）
| 文件 | 职责 |
|---|---|
| `ReceiptDetailView.swift` | 记账票据详情：水平分页预览图、字段展示、编辑入口、删除确认、全屏查看器触发 |
| `FullScreenImageView.swift` | 纯 SwiftUI 全屏多图查看器（翻页、双指缩放最高 4x、放大平移与边界钳制、双击 2.5x 切换） |
| `AddReceiptView.swift` | 添加/编辑票据（标准 `Form` 样式） |
| `AddReceiptViewB.swift` | 添加/编辑票据（拍照优先卡片样式 B，支持追加扫描多页，在「我的 → 开发者模式」切换） |
| `AddReceiptModel.swift` | 方案 B 表单共享 `ObservableObject`（扫描追加/删除、后台 OCR 回填、校验与保存） |
| `ReceiptFormFields.swift` | 表单复用组件：`TypeCapsulePicker`、`MoodCapsulePicker`、`LocationSection` |
| `DocumentScanner.swift` | `VNDocumentCameraViewController` 的 SwiftUI 桥接 |
| `ReceiptOCR.swift` | Vision 文字识别（`zh-Hans` / `en-US`，按 y 轴自顶向下排序）+ 规则提取金额、商家、日期与备注摘要 |
| `LocationService.swift` | `CLLocationManager` 权限处理 + 单次定位 + `CLGeocoder` 逆地理编码（失败回退经纬度） |

#### F. 收藏馆（7 个文件，详见 [collection-design.md](collection-design.md)）
| 文件 | 职责 |
|---|---|
| `CollectionView.swift` | 收藏目录主页面：36pt 大标题、精选轮播、吸顶心情条、按年两列网格、标签区、独立搜索态与 Debug 跳转参数 |
| `CollectionStyle.swift` | 现代画廊黑白灰动态色板、圆角常量、状态栏遮罩、胶囊按钮与按压样式、`Mood.label` 扩展 |
| `CollectionModels.swift` | `CollectionRoute`、`CollectionFilter`、`CollectionSortOrder`、`CollectionCatalog`（编目、精选打分、筛选排序、年份分组、同系列推荐） |
| `CollectionComponents.swift` | 精选轮播、吸顶心情索引、生效筛选 token、年份头、两列网格卡片、标签区、搜索框、空态 |
| `CollectionFilterSheet.swift` | 白色草稿筛选 Sheet（排序 / 年份 / 类型 / 心情 / 标签，实时显示匹配件数） |
| `CollectionAlbumView.swift` | 标签专题页（按年份展示同标签藏品） |
| `CollectionDetailView.swift` | 藏品详情画页（大图翻页、分享、编辑、删除、标签跳转、同系列横向推荐） |

#### G. 旅行导图（2 个文件，详见 [travel-map-design.md](travel-map-design.md)）
| 文件 | 职责 |
|---|---|
| `TravelModels.swift` | 原型模型：`Transport`、`Place`、`TripDay`、`TripPlan`（内置北京 3 天示例数据） |
| `TravelMapView.swift` | iOS 17 SwiftUI `Map` 原型：分天彩色路线、编号标记 `NumberBadge`、全览/切天相机弹簧动画、底部半透明时间轴卡片 |

#### H. 「我的」/ 备份 / 导出 / 预览（6 个文件）
| 文件 | 职责 |
|---|---|
| `MeView.swift` | 「我的」Tab：备份与恢复入口、导出全部 CSV、恢复默认数据、开发者模式（切换添加页样式）、存储错误告警、数据统计 |
| `BackupService.swift` | 单文件 JSON 备份/解析（图片 base64 内嵌，支持含图片 / 仅数据两种模式） |
| `BackupView.swift` | 备份与恢复界面（后台队列打包/解析、遮罩进度条、覆盖恢复二次确认） |
| `DocumentPickers.swift` | `FileExporter` / `FileImporter`（`UIDocumentPickerViewController` 桥接） |
| `CSVExport.swift` | 带 UTF-8 BOM 的 CSV 导出（Excel/Numbers 中文不乱码）+ `ShareSheet`（`UIActivityViewController` 桥接） |
| `Previews.swift` | 17 个 `#Preview`（仅 `#if DEBUG` 编译，使用独立临时沙盒目录） |

---

## 4. 全局视图层级与状态流

### 4.1 根视图层级（`RootView`）

```text
RootView
├── ZStack (alignment: .bottom)
│   ├── TabView(selection: $selection)           # 隐藏系统 tabBar
│   │   ├── .expense    → NavigationStack → ReceiptListView → StatsView / ReceiptListView(子页) / ReceiptDetailView
│   │   ├── .collection → CollectionView (自带 NavigationStack) → CollectionDetailView / CollectionAlbumView
│   │   ├── .travel     → TravelMapView(plan: .sample)
│   │   └── .me         → MeView (自带 NavigationStack) → BackupView
│   └── FloatingTabBar                           # 条件显示：!isSearching && !hidesTabBarForSubPage
├── .overlay → particleLayer                     # 全屏 SpriteKit 粒子层，订阅 BurstCenter.shared，allowsHitTesting(false)
├── .overlay(.top) → UndoBannerHost              # 独立订阅 UndoBannerCenter.shared，盖住导航栏，不触发底层重算
└── .fullScreenCover → AddReceiptView / B        # 根据 @AppStorage("addReceiptStyle") 切换
```

### 4.2 状态隔离设计原则

1. **单一数据源**：所有票据的增删改查经由 `ReceiptStore.shared` 完成，每次落盘递增 `store.version`，驱动列表/统计缓存失效并同步 Widget。
2. **高频/顶层瞬态状态解耦**：
   - `UndoBannerCenter` 仅在 `UndoBannerHost` 内订阅，横幅进出场不会触发整个 `TabView` 重算。
   - `BurstCenter` 仅负责全屏粒子队列；行级尺寸/位置用引用类型 `Metrics` 存放，避免滚动触发视图失效。
3. **搜索态按 Tab 隔离**：`ReceiptListView` 与 `CollectionView` 各自维护 `@State isSearching`，仅单向同步给 `appState.isSearching` 用来收起悬浮 TabBar；切 Tab 时在 `RootView.onChange(of: selection)` 统一重置，防止搜索态跨 Tab 串扰。
4. **子页面隐藏 TabBar 令牌化**：`AppState.subPageTokens: Set<UUID>` 通过 `.hidesFloatingTabBar()` 统一管理所有压栈子页面（统计、统计子列表、票据详情、编辑票据、收藏详情/专题、备份恢复），支持多级压栈与重复 `onAppear` 不出错。

---

## 5. 数据持久化、容错与图片管线

### 5.1 本地存储目录（`Documents/`）

```text
Documents/
├── receipts.json                  # 主索引（原子写入）
├── receipts.json.bak              # 每次写入前备份上一版索引
├── receipts.corrupt-<ts>.json     # 主索引损坏时自动保留的现场文件
└── Receipts/
    └── <receipt.id>/
        ├── page0.jpg              # JPEG 0.85 压缩
        └── page1.jpg
```

### 5.2 容错机制

- **字段容错解码**（`Receipt.init(from:)`）：缺失字段取默认值；未知 `ReceiptType` 回退 `.other`；未知 `Mood` 置 `nil`（防止单条脏数据导致整库解码失败）；日期同时兼容 Unix 时间戳与 ISO8601 字符串。
- **索引损坏自愈**（`ReceiptStore.load()`）：主索引解码失败 → 先复制一份 `receipts.corrupt-<ts>.json` 留存现场 → 尝试加载 `.bak` → 直接修复主索引（不覆盖 `.bak`）→ 写入 `lastError` 在「我的 → 存储状态」提示。

### 5.3 图片三档加载策略

| 场景 | 方法 | 分辨率 | 线程 | 缓存 |
|---|---|---|---|---|
| 列表与收藏网格缩略图 | `ThumbnailImage` → `cachedThumbnail` / `loadThumbnail` | 256–512px | `body` 同步查内存缓存 + `Task.detached` 后台 ImageIO 降采样 + 后 4 行预取 | `thumbnailCache`（`NSCache`） |
| 收藏精选与详情预览 | `cachedPreviewImage` / `loadPreviewImage` / `previewImages(for:)` | 1200–2048px（方向自动校正） | 后台队列异步降采样 | `imageCache`（`NSCache`） |
| 全图备份/原始读写 | `images(for:)` | 原图 | 后台队列 | `imageCache`（`NSCache`） |

---

## 6. 开发、测试与交付工作流

### 6.1 常用 `Makefile` 命令

| 命令 | 作用 |
|---|---|
| `make gen` | 使用 `xcodegen generate` 生成 `ReceiptBook.xcodeproj` |
| `make run` | 编译并安装启动到默认模拟器（`iPhone 15 Pro`） |
| `make verify` / `make deploy` | 验证部署 / 交付安装到模拟器 |
| `make reset-data` | 卸载重装并带 `-seedSampleData` 重新灌入示例数据 |
| `make test` | 清空数据后在模拟器执行 `ReceiptBookUITests` |
| `make ipa` | 本地复现 CI 构建未签名 IPA（`build/ipa/ReceiptBook.ipa`） |

### 6.2 Debug 启动参数

| 参数 | 效果 | 位置 |
|---|---|---|
| `-seedSampleData` | 清除首次灌数标记，空库时重新写入示例数据 | `SampleDataBootstrap.swift` |
| `-seedLargeData` | 直接灌入 2000 条压测数据（覆盖 7 类型、近 400 天） | `SampleDataBootstrap.swift` / `MockData.swift` |
| `-openCollection` | 启动后直接切到收藏馆 Tab | `RootView.swift` |
| `-collectionSearch` / `-collectionFilter` / `-collectionFiltered` / `-collectionGrid` / `-collectionEnd` / `-collectionDetail` / `-collectionAlbum` | 配合 `-openCollection` 直达收藏馆各子状态用于截图/验证 | `CollectionView.swift` |

### 6.3 UI 自动化测试（`UITests/`）

| 测试文件 | 覆盖链路 |
|---|---|
| `FilterUITests.swift` | 记账首页类型胶囊筛选与切回「全部」 |
| `SwipeSettleUITests.swift` | 左滑短距离拖动松手后必吸附到闭合或展开端点 |
| `DeleteUndoUITests.swift` | 左滑删除 + 点击顶层 `undo.banner` 恢复；编辑态进入后行布局零位移校验 |
| `SearchStateUITests.swift` | 进入/取消搜索后切换 Tab，确认搜索态不串扰 |
| `StatsUITests.swift` | 统计页打开、日/月/年维度切换、「回到当前期间」按钮点击 |
| `CollectionUITests.swift` | 收藏详情隐藏/恢复悬浮 TabBar；筛选 Sheet 按年份过滤 |
| `RestoreDefaultsUITests.swift` | 「我的 → 恢复默认数据」二次确认并恢复示例票据 |

### 6.4 CI 自动构建

`.github/workflows/build.yml` 在每次 push 到 `main`（或手动触发 `workflow_dispatch`）时，在 `macos-15` runner 上执行 `xcodegen generate` → 无签名 Release 编译 → 打包 `ReceiptBook.ipa` 并上传 Artifact（保留 7 天，供越狱设备测试安装）。
