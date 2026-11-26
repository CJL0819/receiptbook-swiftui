# 踩坑记录与经验沉淀

> 最后更新：2026-11-26 · 持续记录开发过程中在 SwiftUI / UIKit / SpriteKit / MapKit / 存储与性能上的真实坑点与解法

---

## 一、手势与交互

### 1.1 `ScrollView` 内的按钮偶发点不动（统计期间导航条）
- **现象**：统计页的 `< / >` 切换期间按钮和「回到当前期间」按钮放在 `ScrollView` 顶部时，经常点击无响应或需要点多次。
- **根因**：① `ScrollView` 手势识别器会抢占内部小按钮的触摸；② 「回到当前期间」最初使用 `if !isCurrentPeriod` 条件插入，在动画切换期间布局与命中区域发生错位，导致右侧箭头偶发不可点。
- **方案**：
  1. 将整个 `header`（维度切换 + 期间导航）移出 `ScrollView` 固定在上方；
  2. `StatsPeriodNavigator` 改用单条常驻 `HStack`，左右放置等宽 30pt 槽位，返回按钮用 `opacity` + `allowsHitTesting` 控制显隐，不再条件插删节点。
- **位置**：`Sources/StatsView.swift`、`Sources/StatsComponents.swift`（`StatsPeriodNavigator`）

### 1.2 左滑手势与竖向滚动冲突、系统取消手势导致卡片「停在半路」
- **现象**：列表行横向左滑时卡顿，或滑动中系统把触摸交给 `ScrollView` 后 `DragGesture.onEnded` 不触发，卡片永久卡在半开状态。
- **根因**：逐帧比较 `|dx|` 与 `|dy|` 会因手指轻微上下抖动丢帧；手势被系统取消时只触发 `@GestureState` 复位而不调用 `onEnded`。
- **方案**：
  1. **首次位移锁定方向**（`isHorizontalDrag: Bool?`），竖滑直接放行给 `ScrollView`；
  2. 用 `@GestureState isTracking` 监听手指是否离屏/手势被取消，未收到 `onEnded` 时延迟 250ms 自愈吸附（比定时轮询可靠，不会在手指按住停顿时误收回）；
  3. 手势重识别导致 `translation` 突变（偏离 > 40pt）时按当前 `offset` 重新锚定 `dragStart`；
  4. `settle` 吸附期间用 `isSettling` 加锁，结束时在 `withAnimation completion` 解锁，另在 `onChange(of: offset)` 做非端点兜底自愈。
- **位置**：`Sources/SwipeActionRow.swift`

### 1.3 顶部撤销横幅「轻点与上滑竞争」及快速上滑退场抽搐
- **现象**：① 同时挂 `onTapGesture` 和 `DragGesture` 时，拖动起手延迟不跟手；② 快速上滑触发关闭时，横幅会先弹回原位再往上飞（上下抽搐）。
- **根因**：① 两个手势互相等待判定；② 松手瞬间 `@GestureState liveDrag` 会立刻归零，而此时退场 `removal` 动画刚开始播放。
- **方案**：
  1. 改用单一 `DragGesture(minimumDistance: 0)`，以位移阈值（`dy > 8 || dx > 12`）区分点击撤销与上滑关闭；
  2. 在 `onEnded` 中把松手位置写入 `@State restingDrag`，视觉位移取 `liveDrag < 0 ? liveDrag : restingDrag`，退场动画从松手位置无缝继续上飞；横幅复用换内容时在 `onChange(of: pending.id)` 重置 `restingDrag = 0`。
- **位置**：`Sources/UndoBanner.swift`

### 1.4 列表删除后撤销回来，行状态残留
- **现象**：删除一行后立刻撤销，同 `id` 的行被插回时，仍停留在旧的偏移或 `deleting = true` 状态。
- **根因**：SwiftUI 对相同 `id` 的行在过渡期内会复用 `@State`。
- **方案**：在 `SwipeActionRow.onDisappear` 中显式清理 `pendingSettle`、`offset = 0`、`didDrag = false`、`isDragging = false`、`deleting = false`。
- **位置**：`Sources/SwipeActionRow.swift`

### 1.5 `List`（UICollectionView）与自定义左滑删除冲突
- **现象**：为了追求 2000 条列表极限滚动性能尝试将 `LazyVStack` 换为 `List`，行内 `DragGesture` 会导致列表滚不动；即使改在 window 上挂 `UIPanGestureRecognizer`，List 复用/重建 cell 仍会重置行内 `@State offset`，导致点「删除」前卡片被意外关闭、点击穿透进了详情页。
- **结论**：当前保留 `ScrollView + LazyVStack`；未来若迁 `List`，必须将 `openID + offset` 整体外提至独立 `SwipeHub`，行只做纯展示。
- **详见**：[performance-experiments.md](performance-experiments.md)

---

## 二、动画与视觉

### 2.1 iPhone ProMotion 被锁 60Hz
- **现象**：在 120Hz 高刷设备上滚动与动画始终偏顿。
- **根因**：`Resources/Info.plist` 未声明 `CADisableMinimumFrameDurationOnPhone = true`，SwiftUI/CoreAnimation 默认上限被锁在 60fps。
- **方案**：在 `Resources/Info.plist` 开启 `CADisableMinimumFrameDurationOnPhone = YES`。
- **位置**：`Resources/Info.plist`

### 2.2 统计折线「0 ↔ 有金额」瞬变、切维度不连贯
- **现象**：切换到无数据期间或切日/月/年时，Hero 卡折线瞬间跳变而不是平滑涨落。
- **根因**：① 原始金额未归一化，与全 0 序列插值比例失真；② 不同月份天数（28/30/31）与年模式（12）数组长度不同，无法直接逐点补间；③ 标准库数组未遵循 `VectorArithmetic`。
- **方案**：先按峰值归一化到 `0...1`，再重采样为固定 32 点；自定义 `AnimatableValues: VectorArithmetic` 驱动 `SparklinePath.animatableData`，并显式挂 `.animation(.easeInOut(duration: 0.34), value: values)`。
- **位置**：`Sources/StatsComponents.swift`

### 2.3 SwiftUI 拼接两列滚轮选择器出现「两截高亮胶囊」与年份逗号
- **现象**：① 在月选择器里并排写两个 SwiftUI `Picker(.wheel)`，选中高亮是断裂的两段胶囊；② `Text("\(year)年")` 因本地化格式化把年份显示成 `2,026年`。
- **方案**：① 月选择器改用 `UIViewRepresentable` 封装 `UIPickerView`（`MonthYearWheel`），高亮条整条贯穿两列；② 年选择器用 `Text(verbatim: String(y) + "年")` 禁止千分位分隔。
- **位置**：`Sources/StatsView.swift`

### 2.4 SpriteKit 粒子层 0×0 不出画与首帧闪黑底
- **现象**：① 把粒子 `overlay` 挂在列表内部并用 `GeometryReader` 测量尺寸时，首次布局可能量到 0×0，导致 SpriteKit 场景什么都画不出来；② 直接使用 SwiftUI `SpriteView` 首次出现时有一帧不透明黑底；③ 浅色卡片的白色像素粒子在浅灰背景上几乎看不见。
- **方案**：
  1. 粒子层提升至 `RootView`，直接使用 `UIScreen.main.bounds.size` 初始化画布；
  2. 自建 `UIViewRepresentable` 包装 `SKView`（`SpriteKitHost`），创建时即设 `allowsTransparency = true`、`isOpaque = false`、`backgroundColor = .clear`；
  3. 采样像素 RGB 统一乘 `0.86` 压暗，形成清晰的尘埃质感；`ImageRenderer` 截图时显式注入 `.environment(\.colorScheme, colorScheme)` 与 `.environmentObject(store)`。
- **位置**：`Sources/RootView.swift`、`Sources/ParticleDissolve.swift`、`Sources/SwipeActionRow.swift`

### 2.5 进入/退出批量编辑态整列卡片抖动位移
- **现象**：点击「编辑」或「完成」时，整列卡片先横移或整体弹跳。
- **根因**：在行左侧插入勾选列会改变内部排版宽度；退出编辑态时叠加布局动画会让两套视图互相插值。
- **方案**：勾选徽章用 `.overlay(alignment: .topLeading)` 浮在缩略图左上角（零布局占位）；切换 `editMode` 不包 `withAnimation`，且进入编辑态后靠 `JiggleEffect`（±0.55° 异相摇摆）提供清晰状态反馈。
- **位置**：`Sources/ReceiptListView.swift`、`Sources/JiggleEffect.swift`

### 2.6 筛选条动态吸顶间距引起下拉抖动（已回撤经验）
- **现象**：曾尝试根据滚动偏移给吸顶筛选条动态增减间距或底色，在下拉回弹临界点出现反复触发抖动。
- **教训**：吸顶 header 的几何高度应保持恒定，不要在滚动回调里通过修改布局高度/padding 制造反馈循环。
- **参考提交**：`cfff9e1` → `8200da2` → `b1218c3` → `e5cf54b`

---

## 三、布局与导航

### 3.1 统计页用 `.sheet` 弹出导致撤销横幅被盖住
- **现象**：在统计子页面删除票据时，挂在 `RootView` 顶层的撤销横幅被模态 `sheet` 遮挡看不到。
- **方案**：统计页由 `.sheet` 改为 `.navigationDestination` 推入页面，全链路保持在 `RootView` 同一视图树下，顶层横幅自然覆盖导航栏可见。
- **位置**：`Sources/ReceiptListView.swift`、`Sources/StatsView.swift`

### 3.2 多级子页面隐藏悬浮 TabBar 用布尔值会提前恢复
- **现象**：页面 A → 页面 B 压栈时，两个页面都在 `onAppear`/`onDisappear` 里读写同一个 `Bool`，从 B 返回 A 时 B 的 `onDisappear` 在 A 之后执行会把 `Bool` 置 `false`，导致仍在子页面却露出 TabBar。
- **方案**：改用令牌集合 `AppState.subPageTokens: Set<UUID>`，每个子页面持有一个 `@State token = UUID()`，经由 `.hidesFloatingTabBar()` 登记/注销；集合非空即隐藏。
- **位置**：`Sources/AppState.swift`、`Sources/FloatingTabBar.swift`

### 3.3 Tab 间共用 `isSearching` 导致切 Tab 自动弹出搜索框
- **现象**：记账页与收藏页若直接绑定同一个 `appState.isSearching`，切 Tab 时新页面读到旧值 `true` 会自动拉起搜索。
- **方案**：每个 Tab 持有自己的 `@State isSearching`，仅在 `onChange` 时单向同步到 `appState.isSearching` 控制 TabBar 显隐；`RootView` 在 `onChange(of: selection)` 时统一清零。
- **位置**：`Sources/RootView.swift`、`Sources/ReceiptListView.swift`、`Sources/CollectionView.swift`

### 3.4 `fullScreenCover(isPresented:)` 首次打开全屏看图白屏
- **现象**：先设状态再 `isPresented = true` 或在 `fullScreenCover` 里包 `UIScrollView + AutoLayout`，容易因闭包捕获旧值或尺寸测量为 0 出现白屏。
- **方案**：改用 `.fullScreenCover(item: $viewerItem)`（`ImageViewerItem: Identifiable`），看图器改为纯 SwiftUI `ScrollView` 分页 + `MagnifyGesture` / `DragGesture`。
- **位置**：`Sources/FullScreenImageView.swift`

---

## 四、大数据量与性能

### 4.1 滚动中 `GeometryReader` 写 `@State` 引发整行每帧重建
- **现象**：`SwipeActionRow` 原本用 `@State` 存 `size` 与 `frame`，列表滚动时每帧位置都在变，导致每帧触发视图失效重算。
- **方案**：改为引用类型 `private final class Metrics` 包装在 `@State private var metrics = Metrics()` 中，更新属性不触发 SwiftUI body 重算。
- **位置**：`Sources/SwipeActionRow.swift`

### 4.2 视图 `body` 里同步读盘/解码缩略图与毛玻璃重绘掉帧
- **现象**：列表滚动掉帧、顶层撤销横幅落定收尾顿挫。
- **根因**：① 在 `body` 同步调用 ImageIO 解码或读盘；② 顶层撤销横幅使用毛玻璃会每帧重采样全屏背景；③ 撤销横幅状态订阅挂在 `RootView` 会拖累整棵 `TabView` 重算。
- **方案**：① 抽出 `ThumbnailImage`，`body` 仅查内存缓存，未命中时 `Task.detached` 后台降采样，配合列表后 4 行预取；② 撤销横幅改用高不透明自适应底色 + 独立 `UndoBannerHost` 宿主；③ 拖动卡片时临时关闭阴影。
- **位置**：`Sources/ThumbnailImage.swift`、`Sources/ReceiptStore.swift`、`Sources/UndoBanner.swift`、`Sources/SwipeActionRow.swift`

### 4.3 `ForEach` 全量 diff 与列表/统计重复计算
- **现象**：2000 条数据下每次轻微状态更新都全量过滤、排序、分组（统计每日明细曾为 `O(31 × n)`）。
- **方案**：`ReceiptStore.version` 落盘自增作为缓存键；新增 `ListCache`（含 80 条分页切片缓存）与 `StatsCache`（单遍字典预分组）；`ReceiptRow` 实现 `Equatable` + `.equatable()`。
- **位置**：`Sources/ReceiptStore.swift`、`Sources/ReceiptListView.swift`、`Sources/StatsView.swift`

### 4.4 搜索防抖值与缓存键不一致导致「命中过期缓存」
- **现象**：输入搜索词后，列表结果不刷新或始终停留在防抖前的旧结果。
- **根因**：`listCacheKey` 拼接的是未防抖的 `searchText`，而 `computeVisibleReceipts()` 实际按 `debouncedSearch` 过滤。键先变化会立刻把旧词结果写进新键缓存；180ms 后 `debouncedSearch` 追平 `searchText` 时键不再变化，直接命中脏缓存。
- **方案**：`listCacheKey`、`computeVisibleReceipts()` 与空态文案判定统一使用 `debouncedSearch`，并在 `searchText` 清空时跳过 180ms 延迟立即复位 `debouncedSearch = ""`。
- **位置**：`Sources/ReceiptListView.swift`

### 4.5 `ImageRenderer` 快照与 `.task` 异步缩略图不兼容
- **现象**：如果缩略图组件只在 `.task` 回调里赋值 `@State image`，当左滑删除调用 `ImageRenderer` 同步截取卡片快照时，`.task` 不会执行，导致粒子消散时缩略图区域退化成灰色占位。
- **方案**：`ThumbnailImage` 在 `body` 内优先同步查内存缓存 `store.cachedThumbnail`（零读盘开销），并用 `receipt.id` 校验已加载状态、`store.version` 触发刷新；既保证列表/收藏馆主线程无读盘卡顿，也让 `ImageRenderer` 快照立即可得真实缩略图。
- **位置**：`Sources/ThumbnailImage.swift`、`Sources/ReceiptStore.swift`、`Sources/CollectionComponents.swift`

---

## 五、存储与系统能力

### 5.1 单条脏数据（如未知枚举/历史日期格式）导致整库回退或丢数据
- **方案**：`Receipt.init(from:)` 逐字段容错解码（未知 `Mood` 置 `nil`、日期兼容时间戳与 ISO8601）；每次写盘前备份 `.bak` 并原子写入；主索引彻底损坏时先留存 `receipts.corrupt-<ts>.json` 现场再回退 `.bak` 并立即修复主索引，同时在「我的 → 存储状态」暴露 `lastError`。
- **位置**：`Sources/Receipt.swift`、`Sources/ReceiptStore.swift`

### 5.2 未授权定位时直接调用 `requestLocation()` 必然失败
- **方案**：`LocationService` 检查 `authorizationStatus == .notDetermined` 时先设置 `waitingForAuthorization = true` 并调用 `requestWhenInUseAuthorization()`，待 `locationManagerDidChangeAuthorization` 回调授权通过后再真正发起 `requestLocation()`。
- **位置**：`Sources/LocationService.swift`

### 5.3 未签名越狱 IPA 的小组件数据为空
- **原因**：App Group（`group.com.receiptbook`）依赖签名后的 entitlements；GitHub Actions 打出的无签名 IPA 去掉了签名与 entitlements，小组件读不到共享 `UserDefaults`。
- **对策**：小组件功能需在模拟器或自有开发者账号签名真机上验证。
- **位置**：`Sources/WidgetBridge.swift`、`Widget/ReceiptWidget.swift`、`.github/workflows/build.yml`

---

## 六、已解决隐患归档（2026-11-26 M5 走查修复）

| 优先级 | 位置 | 问题与修法 | 状态 |
|---|---|---|---|
| **P0** | `Sources/ReceiptListView.swift` | `listCacheKey` 改用 `debouncedSearch`，空词立即清防抖，空态判定同步 | ✅ 已修复 |
| **P1** | `Sources/BackupView.swift` | 移除推入页面内重复嵌套的 `NavigationStack`，处理中锁定返回并隐藏悬浮 TabBar | ✅ 已修复 |
| **P1** | `Sources/AppState.swift`、`RootView.swift`、`CollectionDetailView.swift`、`CollectionAlbumView.swift`、`AddReceiptView.swift` | 全站统一迁至令牌版 `.hidesFloatingTabBar()`，移除旧布尔 `hidesTabBar` | ✅ 已修复 |
| **P1** | `Sources/ReceiptStore.swift`、`ThumbnailImage.swift`、`CollectionComponents.swift`、`CollectionDetailView.swift` | 新增 `loadPreviewImage` 并增强 `ThumbnailImage`，收藏馆全部改用异步加载 | ✅ 已修复 |
| **P2** | `Sources/UndoBanner.swift`、`UITests/DeleteUndoUITests.swift` | 撤销横幅补充 `.accessibilityIdentifier("undo.banner")` 并同步 UI 测试 | ✅ 已修复 |
| **P2** | `Sources/StatsView.swift` | 日模式「当日票据」可点进 `ReceiptDetailView`；`previousDelta`/`memorabiliaCount` 进 `StatsCache`；移除未使用 `StatsRoute` 与 `DailyBarChartView.swift` | ✅ 已修复 |
| **P2** | `Sources/ReceiptDetailView.swift`、`ReceiptListView.swift`、`MeView.swift`、`Makefile`、`README.md` | 消除已隐藏 TabBar 页面底部多余 72pt 留白；同步默认示例文案与 `README.md` 文件表 | ✅ 已修复 |
