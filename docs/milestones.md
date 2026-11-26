# 项目里程碑与演进路线图

> 最后更新：2026-11-26 · 记录阶段性交付成果、模块当前成熟度与后续规划

---

## 1. 各模块当前状态全景

| 功能模块 | 成熟度 | 核心已完成能力 | 当前主要缺口 / 待打磨点 |
|---|---|---|---|
| **记账首页** | 🟢 已完善 | 卡片列表、类型筛选、4 项排序、搜索防抖与缓存一致、左滑拉伸删除 + SpriteKit 粒子消散、顶部 5s 撤销横幅、多选摇摆批量编辑、2000 条分页/缓存/预取优化 | 未来若迁 `List`（UICollectionView）需将滑动态外提 `SwipeHub` |
| **统计页** | 🟢 已完善 | 日/月/年三维度、固定不跳动期间导航、`UIPickerView` 两列年月滚轮、深色 Hero 卡 + 归一化可补间折线、3 格指标、分类堆叠构成、趋势柱状图、多维度下钻（含日模式点进票据详情）、全指标缓存 | 按需扩展周维度 / 预算线 / 排行 / 报告图 |
| **收藏馆** | 🟢 已完善 | 现代画廊黑白灰体系、精选轮播、吸顶心情索引、按年两列网格、草稿筛选 Sheet、标签专题、藏品详情与同系列推荐、深浅色适配、已对齐异步缩略图/预览图与令牌化 TabBar 隐藏 | 按需增加收藏页自定义排序或批量管理 |
| **扫描 / 添加 / 编辑** | 🟡 可用，待打磨体验 | `VNDocumentCameraViewController` 多页扫描、Vision OCR 自动提取金额/商家/日期、标准表单 & 拍照优先 B 两套样式、定位 + 地址、心情与标签、编辑态自动收起悬浮 TabBar | 两套添加页代码有重复（标准版可复用 `AddReceiptModel`）；编辑多页图时同步加载预览图可改异步；OCR 识别精度、票据类型推断与相册导入可增强 |
| **票据详情与看图** | 🟡 可用，待细节对齐 | 水平分页预览、全屏双指缩放/双击放大查看器、编辑与删除 | 删除未接入撤销横幅（当前为系统二次确认直接删）；可增加分享能力与视觉升级 |
| **备份 / 导出 / 我的 / 小组件** | 🟢 基本完善 | iCloud Drive 单文件备份/恢复（含图与纯数据）、UTF-8 BOM CSV 导出、损坏索引自动回退 `.bak`、WidgetKit 本月概览小组件、导航栈与文案已对齐 | 大库含图备份可考虑压缩/分片或增量 |
| **旅行导图** | ⚪ 原型阶段 | 完整设计稿（[travel-map-design.md](travel-map-design.md)）+ 北京 3 天静态示例原型（MapKit 分天路线、编号标记、切天/全览相机动画、时间轴卡片） | 尚未实现真实建行程、景点搜索（`MKLocalSearch`）、路线优化算法（最近邻 + 2-opt）、与票据/收藏地点打通、持久化 |

---

## 2. 已完成里程碑回顾

### M0 · 基础框架与核心闭环（2026-10 ~ 2026-11-01）
- 完成 Swift + SwiftUI（iOS 17+）重写，确立「金额可空 = 纪念收藏」产品模型。
- 落地 `ReceiptStore` 本地 JSON + JPEG 存储、`ReceiptOCR` Vision 识别、`DocumentScanner`、标准/拍照优先两套添加表单、CSV 导出、iCloud 单文件备份恢复与 WidgetKit 桌面小组件。
- 完成 XcodeGen（`project.yml`）、`Makefile` 本地模拟器流与 GitHub Actions 自动构建未签名 IPA。
- 输出《旅游导图功能设计文档 v1.0》并落地静态地图原型。

### M1 · 收藏馆 v2 现代画廊重塑（2026-11-02）
- 推翻旧版纸质档案视觉，落地黑白灰克制画廊风（详见 [collection-design.md](collection-design.md)）。
- 实现精选轮播、吸顶心情条、按年两列网格、草稿筛选 Sheet、标签专题页、藏品详情与同系列推荐、深色模式与低饱和纪念票根绘制。

### M2 · 记账首页交互与撤销体系打磨（2026-11-03）
- 定型左滑粘性拉伸删除区（临界高度与卡片圆角对齐，备份滑入式变体 `swipe-slide-variant`）。
- 实现 SpriteKit 全屏卡片像素消散粒子动画与编辑态零位移摇摆多选。
- 撤销提示经 5 轮视觉迭代最终定型为**顶层系统通知横幅**（移入 `RootView` 独立宿主 `UndoBannerHost`，支持点按撤销 + 上滑无抽搐关闭）。
- 解锁 120Hz 高刷（`CADisableMinimumFrameDurationOnPhone`），优化缩略图后台解码与毛玻璃性能开销。

### M3 · 统计页三维度与连贯动效完善（2026-11-03 ~ 2026-11-04）
- 统计页从 sheet 改为 push 推入，统一全站子页面通过令牌计数（`.hidesFloatingTabBar()`）隐藏悬浮 TabBar。
- 完善日/月/年三维度统计、固定不跳动的期间导航条、`UIPickerView` 两列年月滚轮。
- 实现 Hero 卡片高度恒定 + 归一化重采样可补间折线（`SparklinePath` / `AnimatableValues`），所有数值/堆叠条/柱状图原地平滑过渡。
- 扩充 `MockData` 示例数据集覆盖本月每天、上月、近 11 个月、前两年及全部 7 种票据类型。

### M4 · 大数据量性能治理与实验归档（2026-11-04）
- 落地 `ListCache` / `StatsCache`、80 条分页渲染、180ms 搜索防抖、行级 `Equatable` 跳过、缩略图后 4 行预取、引用类型 `Metrics` 消除滚动失效。
- 完成 2000 条数据下 `LazyVStack` vs `List` vs `drawingGroup()` 压测实验，沉淀 [performance-experiments.md](performance-experiments.md)，确定当前保留 `LazyVStack`。

### M5 · 代码体检、隐患修复与文档基建（2026-11-26）
- ✅ 修复 `ReceiptListView` 搜索防抖与 `listCacheKey` 错配（改为 `debouncedSearch` 并即时清除空搜索），统一空态判断与子页面底部留白。
- ✅ 移除 `BackupView` 嵌套 `NavigationStack` 并在执行期间锁定返回、隐藏悬浮 TabBar。
- ✅ 全站统一到令牌版 `.hidesFloatingTabBar()`（覆盖收藏详情/专题、编辑票据、备份页），移除旧布尔 `AppState.hidesTabBar`。
- ✅ 收藏馆 `CollectionFeaturedCard` / `CollectionCard` / `CollectionDetailView`「同系列」全部改用异步图片加载（新增 `ReceiptStore.loadPreviewImage` 并增强 `ThumbnailImage` 同步缓存直出）。
- ✅ 统计页日模式「当日票据」支持点进 `ReceiptDetailView`，`previousDelta` 与 `totalMemorabiliaCount` 纳入 `StatsCache`，清理 `DailyBarChartView.swift` 与 `StatsRoute`。
- ✅ 修复 `ReceiptDetailView` 底部多余留白、同步 `DeleteUndoUITests`（`undo.banner`）、`MeView` / `Makefile` / `README.md` 文案，建立 `docs/` 完整文档体系。

---

## 3. 下一阶段规划（Next Up）

### M6 · 录入与票据详情体验升级（按需排期）
- [ ] 合并 `AddReceiptView` 与 `AddReceiptViewB` 的底层表单状态到 `AddReceiptModel`，减少维护两套保存/OCR 逻辑。
- [ ] 增强 `ReceiptOCR`：支持更多发票/火车票/机票版式，尝试自动推断 `ReceiptType` 与支持从相册导入图片（`PhotosPicker`）。
- [ ] 票据详情页统一视觉质感，补充分享与「删除可撤销」体验。

### M7 · 旅行导图真实功能建设（参照 `travel-map-design.md`）
- [ ] **Travel M1**：新建/管理行程、城市与日期设定、`MKLocalSearch` 搜索添加景点、行程持久化。
- [ ] **Travel M2**：距离矩阵（`MKDirections` 缓存）+ 端上最近邻 / 2-opt 路线优化 + 分天排程与时间轴生成。
- [ ] **Travel M3–M4**：地图选点联动、`presentationDetents` 底部行程卡、交通线型差异化、一键跳转 Apple Maps 导航；探索与收藏馆/记账票据按行程/地点关联。
