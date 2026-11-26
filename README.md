# 小票收纳（SwiftUI 版）

把「小票收纳」用 **Swift + SwiftUI** 重写。产品定位是「票据/票根**收藏夹**」而非纯记账本：**金额可空**——留空即「纪念收藏」（票根、门票、纪念小票、机票等，只收藏不记账），有金额才计入账与统计。

## 功能

- **首次启动自动灌入默认示例票据**（覆盖本月每天、上月、近 11 个月、前两年、全部 7 种票据类型与纪念收藏，附现场绘制的小票与纪念票根图片），装到真机上即可看到完整效果；删光后不会再自动补
- **记账**：有金额的票据列表（吸顶类型筛选 + 4 种日期/金额排序、卡片式行、类型彩色胶囊、相对日期「今天/昨天」），自定义左滑删除（粘性拉伸圆角删除区 + SpriteKit 粒子消散动画 + 震动反馈 + 顶部 5 秒撤销横幅），摇摆多选批量删除，多页票据在缩略图右下角显示页数角标；大数据量支持缓存、分页渲染与缩略图后台预取。
- **发现（消费种草与想去）**：基于「真实消费凭证」的好店与体验推荐（纯端上本地闭环，预留 `DiscoverFeedProvider` 社区扩展协议）——
  广场精选流支持品类 / 城市筛选、点赞与「想去」；「我的安利」可从记账记录或票据详情一键生成带「实付认证」的推荐，支持消费隐私脱敏区间展示与**一键导出浅/深色海报分享卡**；「想去」清单按待打卡/已打卡管理（详见 [docs/modules/discover.md](docs/modules/discover.md)）。
- **扫描 / 编辑**：SwiftUI 表单 + `VNDocumentCameraViewController` 桥接扫描，Vision OCR 自动填金额/商家/日期；详情页可编辑、也可一键「写成消费安利」。
- **统计**：仅计入有金额的票据；支持**日 / 月 / 年**三维度切换与自定义滚轮选期；深色 Hero 大卡（含归一化可补间折线与同比徽章）、指标行、分类堆叠构成、趋势柱状图、每日/当日明细与多级下钻，并提示纪念票据张数。
- **票据图片**：详情页点击可全屏缩放；列表与发现封面走后台 ImageIO 降采样（不阻塞主线程与大内存）。
- **票据类型**：小票 / 门票 / 车票 / 机票 / 发票 / 收费条 / 其他（顺序即筛选条顺序）。
- **iCloud 云端备份**：一键备份到 iCloud Drive（含图片/仅数据两种），换机或误删可恢复。
- **桌面小组件**：主屏幕显示本月支出与纪念票据概览（WidgetKit）；主 App 每次保存后调用 `WidgetCenter.reloadAllTimelines()` 立即刷新。
- **旅行导图（原型）**：iOS 17 SwiftUI `Map` 分天路线 + 编号标记 + 相机动画 + 时间轴联动（详见 [docs/travel-map-design.md](docs/travel-map-design.md)）。

> 更多架构说明、功能模块文档、里程碑与踩坑记录见 [docs/README.md](docs/README.md)。

## 快速开始

```bash
brew install xcodegen        # 只需一次
make gen                     # 由 project.yml 生成 ReceiptBook.xcodeproj
make run                     # 编译 + 装进 iOS 17+ 模拟器 + 启动
make seed                    # 可选：灌入默认示例数据（仅 Debug）
make verify                  # 装到验证机（自动灌示例数据）
make deploy                  # 编译并装到 iPhone 15 Pro 启动
make reset-data              # 重置体验机数据为默认示例
make test                    # 运行 UI 自动化测试
make ipa                     # 本地复现 CI：出未签名 IPA（越狱机用）
make help                    # 全部命令 + 当前自动选中的模拟器
```

在 Xcode 里就是打开工程后 `⌘R`；调 UI 时按 `⌥⌘↩` 打开 Canvas，`Sources/Previews.swift` 里有 15 个预览（整页 + 组件）。

> **纪律**：新增或删除 `Sources/` 下的 `.swift` 文件后，必须重新 `make gen`；否则工程引用不会同步（编译会报 `cannot find ... in scope` 或文件缺失）。同理，改过 `project.yml` 也要重新生成。

## 文件结构

| 文件 | 职责 |
|---|---|
| `ReceiptBookApp.swift` | `@main` 入口（SwiftUI `App` 生命周期） |
| `RootView.swift` | 四 Tab（记账 / 发现 / 旅行 / 我的）+ 悬浮 Tab 栏 + 粒子层 + 顶层撤销横幅 |
| `FloatingTabBar.swift` | 悬浮胶囊 Tab 栏与子页面令牌隐藏修饰器 `.hidesFloatingTabBar()` |
| `AppState.swift` | 跨视图 UI 状态（搜索态、子页面令牌集合、添加页样式枚举） |
| `UndoBanner.swift` | 全局撤销中心 + 顶层系统通知式撤销横幅（5 秒倒计时 / 点按撤销 / 上滑关闭） |
| `Receipt.swift` | `ReceiptType` + `Mood` + `Receipt`（Codable，容错解码）+ 标签解析 |
| `ReceiptStore.swift` | `ObservableObject` 单例存储 + 图片缓存/异步降采样 + 备份恢复 + 损坏索引保护 |
| `ReceiptOCR.swift` | Vision OCR 抽取金额/商家/日期/摘要 |
| `ReceiptListView.swift` | 记账主列表与统计下钻复用列表（含 `ReceiptRow`、`ListCache`、分页、搜索防抖、批量编辑） |
| `ReceiptFilterBar.swift` | 吸顶类型胶囊筛选条 + 排序菜单（`ReceiptSortOrder`） |
| `SwipeActionRow.swift` | 卡片式自定义左滑删除容器（方向锁、粘性拉伸、手势自愈吸附） |
| `DissolveBurst.swift` / `ParticleDissolve.swift` | SpriteKit 卡片像素粒子消散特效 |
| `JiggleEffect.swift` | 编辑态卡片轻微摇摆动效 |
| `ThumbnailImage.swift` | 后台异步降采样缩略图组件 |
| `StatsView.swift` | 统计页（日 / 月 / 年三维度、`StatsCache`、滚轮选期、下钻导航） |
| `StatsComponents.swift` | 统计页组件（Hero 卡归一化可补间折线、指标行、分类构成、趋势柱状图、每日明细行） |
| `DiscoverModels.swift` | 发现模型：`DiscoverPost`、`WishlistItem`、口碑/品类/主题、`DiscoverFeedProvider` 协议与本地精选流 |
| `DiscoverStore.swift` | 发现本地持久化中心（`discover.json`：我的安利、点赞、想去清单） |
| `DiscoverView.swift` | 发现主页面：广场推荐流、我的安利（含最近消费一键写安利）、想去待打卡/已打卡清单 |
| `DiscoverComponents.swift` | 发现组件：分段切换、品类+城市筛选条、推荐卡、实拍/画报封面、口碑与实付认证徽章 |
| `DiscoverDetailView.swift` | 推荐详情：多图翻页、消费参考、关联原账单跳转、点赞/想去/分享卡操作栏 |
| `DiscoverComposerSheet.swift` | 写安利/编辑表单（支持关联记账票据自动带入、隐私脱敏预览）+ 手动记想去弹窗 |
| `DiscoverShareCardSheet.swift` | 浅/深色种草分享海报页，`ImageRenderer` 导出高清图调用系统分享 |
| `ReceiptDetailView.swift` | 票据详情 + 编辑 + 删除 + 一键写成消费安利 |
| `AddReceiptView.swift` | 添加/编辑表单（标准样式） |
| `AddReceiptViewB.swift` | 添加/编辑表单（拍照优先样式，可在「我的」切换） |
| `AddReceiptModel.swift` | 拍照优先表单的共享模型（OCR + 保存） |
| `ReceiptFormFields.swift` | 类型/心情胶囊选择器 + 地点区块 |
| `DocumentScanner.swift` | `VNDocumentCameraViewController` 的 SwiftUI 桥接 |
| `LocationService.swift` | CoreLocation 定位 + 反地理编码 |
| `FlowLayout.swift` | 流式换行布局（胶囊选择器 / 标签） |
| `CSVExport.swift` | CSV 导出（UTF-8 BOM，含详细地址列）+ 分享面板 |
| `FullScreenImageView.swift` | 纯 SwiftUI 多图全屏缩放查看器 |
| `BackupService.swift` | iCloud 备份/恢复（单文件、图片内嵌） |
| `BackupView.swift` | 备份与恢复界面 |
| `DocumentPickers.swift` | 文件导出/导入桥接（`UIDocumentPickerViewController`） |
| `Formatters.swift` / `Haptics.swift` | 千分位金额格式化 / 触觉反馈封装 |
| `WidgetBridge.swift` | 主 App → 小组件共享数据桥接（含时间线刷新） |
| `TravelModels.swift` / `TravelMapView.swift` | 旅行导图模型与原型（分天路线 + 时间轴联动） |
| `SampleDataBootstrap.swift` / `MockData.swift` | 首次启动自动灌数、Debug 参数灌数/压测数据与现场绘制小票图片 |
| `Previews.swift` | 15 个 `#Preview`（仅 Debug，示例数据走独立临时目录） |
| `MeView.swift` | 「我的」：备份/导出、样式切换、恢复默认数据、存储状态、关于 |
| `Widget/ReceiptWidget.swift` | 桌面小组件（WidgetKit，独立 Extension） |
| `UITests/` | 7 个 UI 自动化测试套件（筛选、左滑吸附、删除撤销、搜索隔离、统计、发现、恢复数据） |
| `docs/` | 项目架构、功能模块文档、里程碑、踩坑记录与性能实验文档（见 [docs/README.md](docs/README.md)） |
| `Resources/LaunchScreen.storyboard` | 启动画面（logo + App 名 + 背景色） |
| `Resources/Icon-1024.png` | 仅用于 App Store Connect 上传（构建不引用，图标以 Asset Catalog 为准） |
| `Makefile` | `gen / run / verify / deploy / reset-data / test / seed / ipa / devices / clean` |
| `project.yml` | XcodeGen 工程描述（含 App Group 与隐私清单） |
| `Entitlements/` | App Group 权限（由 `project.yml` 的 `properties` 生成） |

## 技术栈

- **UI**：SwiftUI（iOS 17+）
- **状态管理**：Combine（`ObservableObject` / `@Published` / `@EnvironmentObject`）
- **扫描 / OCR**：VisionKit（`VNDocumentCameraViewController`）+ Vision（`VNRecognizeTextRequest`）
- **地图**：MapKit（`Map` / `MapPolyline` / `MapCameraPosition`）
- **云端备份**：iCloud Drive / 文件 App（`UIDocumentPickerViewController` + `UniformTypeIdentifiers`）
- **桌面小组件**：WidgetKit + App Group + `WidgetCenter`
- **存储**：本地 JSON 索引 + JPEG 图片（Documents）

## 构建（Xcode · iOS 17+）

**方式一：XcodeGen（推荐）**

```bash
make gen && make run
```

**方式二：手动创建工程**

1. Xcode → New → iOS App（SwiftUI，名称 `ReceiptBook`，Bundle ID `com.receiptbook`，Deployment Target **17.0**）。
2. 把 `Sources/` 下所有 `.swift` 拖进主 target；`Assets.xcassets` 一并加入。
3. 新建 Widget Extension target，把 `Widget/ReceiptWidget.swift` 加进去。
4. 主 App 与 Widget 的 Signing & Capabilities 都开 **App Group**，填 `group.com.receiptbook`。
5. 图标走 Asset Catalog（`AppIcon`）；启动屏是 `Resources/LaunchScreen.storyboard`（logo 用 `LaunchLogo`，背景用 `LaunchBackground` 颜色）。

## 云构建 IPA（GitHub Actions）

推送代码到 `main` 分支后，GitHub Actions 会自动在云端生成**未签名 IPA**（越狱设备用），产物以 Artifact 形式提供：

1. GitHub 仓库 → Actions → 最新一次运行 → Artifacts → 下载 `ReceiptBook-ipa`（zip）。
2. 解压得到 `ReceiptBook.ipa`，传到手机（AirDrop / iCloud / 微信「文件」）。
3. 越狱设备（已装 AppSync Unified）用 **Filza** 打开 IPA → 点「安装」。

> 未签名 IPA 仅用于越狱设备。若要上架 App Store / 正常侧载，需在 `.github/workflows/build.yml` 里换成你自己的开发者账号签名。

## 备份 / 恢复 与 桌面小组件

- **备份**： 「我的」→「备份与恢复」→「备份到 iCloud Drive（含图片 / 仅数据）」/「从备份恢复」。备份为单个 JSON 文件，通过系统文件选择器保存。打包/恢复都在后台执行并显示进度；恢复会二次确认（覆盖不可撤销）。
- **小组件**：`Widget/ReceiptWidget.swift` 由 `ReceiptWidget` Extension target 编译；主 App 每次持久化后通过 `WidgetBridge` 把概览写入 App Group 共享 UserDefaults，并立即刷新时间线。
- **注意**：App Group 依赖**签名后的 entitlements**。未签名的越狱 IPA 没有 entitlements，小组件读不到数据（显示 0）。验证小组件请用模拟器或用你自己的开发者账号签名真机。

## 数据兼容

与旧版共用同一套存储格式（`Documents/receipts.json` + `Documents/Receipts/` 图片），旧数据无需迁移。旧票据都有金额，按「记账」处理；新增字段（地点/地址/心情/标签）缺失时按空处理。

解码是容错的：未知的心情字符串按「无」处理、日期同时兼容 Unix 时间戳与 ISO8601，单条脏数据不会让整个索引解码失败。若主索引彻底解不开，会先另存一份 `receipts.corrupt-<时间戳>.json` 保留现场，再回退到 `.bak`，并在「我的 → 存储状态」里提示。

## 隐私

`Resources/PrivacyInfo.xcprivacy` 已声明：不做跟踪、不收集数据；使用了 UserDefaults（原因码 `CA92.1`）。
