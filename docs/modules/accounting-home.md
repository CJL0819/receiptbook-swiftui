# 功能模块文档 · 记账首页

> 状态：核心功能与体验已完善（2026-11-04 阶段收口） · 关联文档：[performance-experiments.md](../performance-experiments.md) / [swipe-delete-variants.md](../swipe-delete-variants.md)

---

## 1. 模块定位与覆盖文件

记账首页是 App 默认落地的第一 Tab（`RootTab.expense`），负责**全部有金额票据的浏览、筛选、排序、搜索、单条/批量删除与撤销、进入统计与票据详情**。同时，`ReceiptListView` 通过 `Filter` 枚举**复用于统计页下钻的所有子列表页面**（某类型、某日、某月、某类型在某日/月/年）。

| 文件 | 职责 |
|---|---|
| `Sources/ReceiptListView.swift` | 列表主容器（`ReceiptListView`）、7 种 `Filter`、结果缓存 `ListCache`、分页渲染、批量编辑、行视图 `ReceiptRow` 与类型胶囊 `ReceiptTypePill` |
| `Sources/ReceiptFilterBar.swift` | 吸顶筛选排序条（横向类型胶囊 + 排序菜单）、`ReceiptSortOrder` 4 种排序 |
| `Sources/SwipeActionRow.swift` | 卡片式左滑删除容器（方向锁、粘性拉伸红区、手势自愈吸附、快照触发粒子） |
| `Sources/DissolveBurst.swift` / `Sources/ParticleDissolve.swift` | 删除瞬间整行卡片像素采样 → SpriteKit 彩色粒子向上飘散 |
| `Sources/UndoBanner.swift` | 顶层系统通知式撤销横幅（5 秒环形倒计时、点按撤销、上滑关闭） |
| `Sources/JiggleEffect.swift` | 批量编辑态 ±0.55° 异相轻微摇摆动效 |
| `Sources/ThumbnailImage.swift` | 列表缩略图异步降采样加载器 |

---

## 2. 页面结构与复用模式

### 2.1 七种入口模式（`ReceiptListView.Filter`）

| Filter | 入口来源 | 导航栏标题 | 顶部汇总卡 | 类型筛选胶囊 | 右上角「统计」 | 悬浮 TabBar |
|---|---|---|---|---|---|---|
| `.expense` | 根 Tab「记账」 | 记账 | 无 | 显示（有数据时） | 显示（左侧「编辑」） | 显示（搜索时收起） |
| `.type(type)` | 分类入口 | `<类型名>` | 显示（含占总支出%） | 隐藏，仅平铺排序 | 隐藏（右上角「编辑」） | 隐藏 |
| `.typeInMonth(type, month)` | 统计页（月）点分类 | `<类型名> · M月` | 显示（含占当月%） | 隐藏，仅平铺排序 | 隐藏（右上角「编辑」） | 隐藏 |
| `.typeInDay(type, day)` | 统计页（日）点分类 | `<类型名> · M月d日`（跨年带年份） | 显示 | 隐藏，仅平铺排序 | 隐藏（右上角「编辑」） | 隐藏 |
| `.typeInYear(type, year)` | 统计页（年）点分类 | `<类型名> · yyyy年` | 显示 | 隐藏，仅平铺排序 | 隐藏（右上角「编辑」） | 隐藏 |
| `.day(day)` | 统计页点柱/点每日明细 | `M月d日` | 显示（当日支出） | 隐藏，仅平铺排序 | 隐藏（右上角「编辑」） | 隐藏 |
| `.month(month)` | 统计页（年）点月柱 | `M月` | 显示（`M月支出`） | 隐藏，仅平铺排序 | 隐藏（右上角「编辑」） | 隐藏 |

### 2.2 布局层次

```text
NavigationStack
└── ReceiptListView
    ├── .safeAreaInset(.top) → summaryHeader（仅子页面；删空时保持高度恒定，仅 opacity 淡出防跳动）
    ├── ScrollView
    │   └── LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders])
    │       └── Section
    │           ├── header: ReceiptFilterBar（吸顶，随导航栏搜索展开自然联动）
    │           └── ForEach(displayedReceipts) → SwipeActionRow → ReceiptRow.equatable()
    ├── .overlay → emptyState（按搜索 / 类型 / 各统计维度输出精确空态文案与图标）
    └── .safeAreaInset(.bottom) → 悬浮 TabBar 底部预留高度
```

---

## 3. 核心交互设计

### 3.1 筛选、排序与搜索

- **类型胶囊**：按 `ReceiptType.allCases` 排列（小票、门票、车票、机票、发票、收费条、其他），横向滚动并在左右两端以 `LinearGradient` 遮罩淡出，避免压住右侧排序按钮；再次点击已选中类型即取消筛选回到「全部」。
- **排序菜单**：支持 `日期·新到旧`、`日期·旧到新`、`金额·高到低`、`金额·低到高`，主列表用胶囊按钮（非默认排序时高亮 `accentColor`），子页面采用轻量平铺文字样式；列表无结果时自动隐藏排序与胶囊条。
- **搜索**：原生 `.searchable`，同时匹配商家、备注、类型名、地点、详细地址与标签；输入做 180ms 防抖；本页独立维护 `@State isSearching` 防止切换 Tab 时串状态。

### 3.2 卡片行（`ReceiptRow`）

- 左侧 64pt 宽缩略图，高度自适应内容：有地点/地址时 84pt，无地点时收敛到 68pt；多页票据在右下角显示页数胶囊角标。
- 中间显示标题（商家为空时回退类型名，最多 2 行）、彩色 `ReceiptTypePill`、可选地点（优先 `location`，无则回退 `address`）。
- 右侧显示等宽数字金额（`monospacedDigit()`）与相对时间（今天 / 昨天 / 本年 `M月d日 HH:mm` / 跨年 `yyyy年M月d日`）；纪念票据出现在日期子页时右侧展示「纪念」胶囊。

### 3.3 左滑删除 + 粒子消散 + 顶部撤销横幅

完整链路：`左滑露出红区` → `点击删除` → `整行快照碎裂飘散` → `列表平滑收起` → `延迟 120ms 弹出顶部通知横幅` → `5 秒内点按恢复 / 上滑静默关闭`。

- **左滑容器（`SwipeActionRow`）**：
  - 仅在首次明显位移时锁定横/竖方向（`isHorizontalDrag`），竖滑立即交还 `ScrollView`；
  - 默认采用**粘性拉伸式**红区（宽度跟随位移，最窄时高度与卡片圆角对齐，平滑长满，支持超拉 70pt 阻尼回弹；不提供「一滑到底直接删」以防误删）；
  - 拖动时关闭阴影避免逐帧重绘掉帧；使用 `@GestureState isTracking` + 250ms 延迟自愈吸附，解决 `ScrollView` 抢手势导致 `onEnded` 缺失停在半路的问题；
  - 同一时刻只允许展开一行（`openRowID`）。
- **粒子消散（`ParticleDissolve`）**：
  - 删除前无动画归位卡片，用 `ImageRenderer` 带当前 `colorScheme` 截取卡片快照；
  - 通过 `BurstCenter.shared` 投递到 `RootView` 全屏透明 `SKView`，按 5pt 网格采样像素（浅色卡片统一压暗 86% 形成尘埃质感），生成 GPU 批量绘制圆点向上飘散（1.4–2.0s）。
- **撤销横幅（`UndoBanner`）**：
  - 删除前通过 `store.snapshot(items)` 保存元数据与原始 JPEG 字节（不解码）；
  - 横幅挂在 `RootView` 最上层独立宿主 `UndoBannerHost`，固定于安全区顶部盖住导航栏，不随列表滚动或搜索栏收起抖动；
  - 单一 `DragGesture(minimumDistance: 0)` 同时区分轻点（撤销）与上滑（关闭不撤销），用 `restingDrag` 承接 `@GestureState` 归零避免退场抽搐。

### 3.4 批量编辑模式

- 点击「编辑」进入多选态：关闭左滑、隐藏右箭头、在缩略图左上角以 `.overlay` 浮动勾选徽章（不占布局宽度），并附加 `JiggleEffect` 轻微摇摆；退出编辑态不加布局动画，确保整列卡片零位移、零抖动（有 `EditModeLayoutUITests` 守护）。
- 批量删除复用同一套 `store.delete(items)`（单次落盘）+ `UndoBannerCenter` 撤销机制。

---

## 4. 大数据量性能优化（已合入）

详见 [performance-experiments.md](../performance-experiments.md)，核心落地策略包括：

1. **计算结果缓存（`ListCache`）**：缓存过滤/搜索/排序结果、总金额、计账笔数及当前分页切片。
2. **分页渲染**：每次只向 `ForEach` 交付 `pageLimit`（初始 80 条），滚到末尾自动 `+80`。
3. **行级等值跳过**：`ReceiptRow: Equatable` + `.equatable()`，避免 `openRowID` 等父状态变更引发全量行重算。
4. **引用类型度量**：`SwipeActionRow.Metrics` 改为 `final class`，滚动更新 `frame` 不触发 SwiftUI View 失效。
5. **异步缩略图 + 预取**：`ThumbnailImage` 后台 ImageIO 降采样，并在行 `onAppear` 时预取后 4 行缩略图。
6. **120Hz 解锁**：`Info.plist` 开启 `CADisableMinimumFrameDurationOnPhone = true`。

---

## 5. 演进与最近修补

### 2026-11-26 修补记录
- ✅ **修复搜索防抖与缓存键错配**：`listCacheKey` 改用 `debouncedSearch`，空词立即清除防抖、`emptySymbol` / `emptyMessage` 与 `debouncedSearch` 保持一致。
- ✅ **同步撤销横幅测试定位**：`UndoBannerView` 增加 `.accessibilityIdentifier("undo.banner")`，同步更新 `DeleteUndoUITests`。
- ✅ **消除子页面底部多余留白**：`isFiltered == true` 时底部预留高度收为 `0`。
- ✅ **粒子快照同步命中缓存**：`ThumbnailImage` 优先同步读取内存缓存，消除 `ImageRenderer` 截图时缩略图呈占位灰块的问题。

### 后续演进方向
- 若列表规模进一步扩大且希望切到 `List`（UICollectionView 底座），按 [performance-experiments.md](../performance-experiments.md) 结论，需将 `openID + offset` 整体提升到独立 `SwipeHub`，行只做纯展示渲染。
- 视需要补齐子列表（如某月/某类）一键导出 CSV 入口。
