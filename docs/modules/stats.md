# 功能模块文档 · 统计页

> 状态：核心功能与动画体验已完善（2026-11-04 阶段收口）

---

## 1. 模块定位与覆盖文件

统计页由记账首页右上角「统计」按钮**推入（push）**进入（非弹层，以保证在统计子页面删除票据时，根视图顶层的撤销横幅不被 sheet 遮挡），进入时自动通过 `.hidesFloatingTabBar()` 隐藏悬浮 Tab 栏。

只统计**有金额的票据（`amount != nil`）**；若库中存在纪念收藏票据，会在页面底部以胶囊提示不计入支出统计。

| 文件 | 职责 |
|---|---|
| `Sources/StatsView.swift` | 统计主视图（`StatsView`）、路由 `StatsPush`、维度 `StatsScope`（日/月/年）、`StatsCache` 统计缓存、时间选择弹窗 `DatePickerSheet` 与两列年月滚轮 `MonthYearWheel` |
| `Sources/StatsComponents.swift` | 设计常量 `StatsStyle`、卡片修饰器 `.statsCard()`、分段控件 `StatsScopeSwitch`、期间导航 `StatsPeriodNavigator`、深色大卡 `StatsHeroCard`（含归一化可补间折线 `SparklinePath` / `AnimatableValues`）、三格指标行 `StatsMetricRow`、分类构成卡 `StatsCompositionCard`、趋势柱状图 `StatsTrendCard`、每日明细行 `StatsDayRow` |

---

## 2. 页面信息架构与三维度视图

```text
StatsView（背景色铺满安全区，隐藏滚动条）
├── 固定顶部 header（位于 ScrollView 外部，防止滚动手势吞掉按钮点击）
│   ├── StatsScopeSwitch          # 胶囊分段切换：日 / 月 / 年（matchedGeometryEffect 滑块）
│   └── StatsPeriodNavigator      # ‹  [对称占位]  2026年11月  [回当前]  ›（点击标题弹滚轮选择）
└── ScrollView
    ├── StatsHeroCard             # 墨黑→深靛蓝渐变大卡：期间标题、同比徽章、大字总支出、笔数/均值、归一化可补间折线
    ├── StatsMetricRow            # 3 个等宽圆角指标格：笔数 / 单均(或日均/月均) / 最大单笔
    ├── modulesBlock              # 无数据时显示 emptyCard，有数据时按维度渲染：
    │   ├── StatsCompositionCard  # 分类构成（所有维度均有）：堆叠彩色占比条 + 分类行列表 → 点击下钻
    │   ├── [日模式] dayReceiptList # 当日票据清单 → 点击进票据详情
    │   ├── [月模式] StatsTrendCard（每日支出柱状图，高亮今日）+ dayList（每日明细行）→ 点击下钻
    │   └── [年模式] StatsTrendCard（每月支出 12 柱图，高亮本月）→ 点击柱子下钻至该月
    └── memorabiliaNote           # 若存在纪念收藏，提示「另有 N 张纪念票据，不计入支出统计」
```

### 三维度差异对照

| 维度 (`StatsScope`) | 期间标题格式 | 选择器粒度 (`DatePickerSheet`) | 均值口径 | Hero 折线数据源 | 环比对象 (`previousDelta`) | 专属模块 |
|---|---|---|---|---|---|---|
| **日 (`.day`)** | `yyyy年M月d日`（始终带年份） | 系统 `.wheel` 日期滚轮（年月日） | 单均（总支出 ÷ 笔数） | 贴底平线（`[]` 归一化为 0） | 前一天 | 当日票据清单（可点进详情） |
| **月 (`.month`)** | `yyyy年M月` | 自定义 `UIPickerView` 两列滚轮（年 \| 月） | 日均（当月按已过天数，历史月按整月天数） | 当月每日支出序列 | 上一个月 | 每日支出柱状图 + 每日明细列表 |
| **年 (`.year`)** | `yyyy年` | SwiftUI `.wheel` 年份滚轮 | 月均（当年按已过月数，历史年 ÷ 12） | 当年 12 个月支出序列 | 上一年 | 每月支出柱状图 |

> 三维度共享统一的可选年份范围：`1990 ... (当年 + 5)`（`DatePickerSheet.yearBounds`）。

---

## 3. 核心交互与动效细节

### 3.1 恒定布局与防误触设计

- **期间导航条置于 `ScrollView` 外**：避免系统滚动手势抢占 `< / > / 回当前` 的点击事件。
- **常驻槽位（无条件插入）**：`StatsPeriodNavigator` 中「回到当前期间」按钮始终占 30pt 槽位（左侧放对称 `Color.clear` 保持居中），仅通过 `opacity` 与 `allowsHitTesting` 控制显隐，彻底解决条件 `if` 插入引起动画期间命中区域错位、右箭头偶发点不动的问题。
- **Hero 卡高度恒定**：顶部同比徽章行固定 24pt 高度（无对比数据时用透明占位），副标题与金额均限单行等比缩放，折线区常驻 44pt 高度，切换有/无数据期间时整页零跳动。
- **两列年月滚轮（`MonthYearWheel`）**：改用 `UIPickerView` 桥接而非拼接两个 SwiftUI `Picker`，保证选中高亮条一整条贯穿「年 | 月」两列，与系统日期轮视觉一致。

### 3.2 连贯数值与图形补间动画

切维度（日/月/年）或切期间时，不采用整块淡入淡出，而是让视觉元素**原地连续补间**（0.3s `easeInOut`）：

1. **归一化可补间折线（`SparklinePath` + `AnimatableValues`）**：
   - 将不同长度的序列先按峰值归一化到 `0...1`，再线性重采样到固定 32 个点；
   - 实现 `VectorArithmetic` 协议 `AnimatableValues` 驱动 `Shape.animatableData`；
   - 显式挂 `.animation(.easeInOut(duration: 0.34), value: values)`，实现「无金额平线 ↔ 有金额曲线」和「日/月/年切换」的平滑回涨与回落，不会瞬变。
2. **稳定 ID 防闪烁**：`StatsMetric` 以 `title` 作为 `id`，`StatsCategorySlice` 以 `type.rawValue` 为 `id`，切期时视图原地复用配合 `.contentTransition(.numericText())`，堆叠条宽度、柱状图高度、行内金额/百分比原地过渡。
3. **百分比防折行**：分类行百分比固定 `minWidth: 40` + `layoutPriority(1)` + `lineLimit(1)` + `minimumScaleFactor(0.7)`，防止 `%` 符号掉行。
4. **支出颜色语义**：同比上涨显示暖橙色（`systemOrange`），下降显示绿色（`systemGreen`），契合消费控制直觉。

### 3.3 下钻导航链路（`StatsPush`）

| 触发位置 | 路由 | 目标视图 |
|---|---|---|
| 分类构成行（日 / 月 / 年） | `.typeIn(type, referenceMonth, scope)` | `ReceiptListView(filter: .typeInDay / .typeInMonth / .typeInYear)` |
| 月模式柱状图 / 每日明细行 | `.day(day)` | `ReceiptListView(filter: .day(day))` |
| 年模式柱状图 | `.month(date)` | `ReceiptListView(filter: .month(date))` |
| 日模式「当日票据」行 | `.receipt(receipt)` | `ReceiptDetailView(receipt: receipt)` |

---

## 4. 性能与缓存机制（`StatsCache`）

- 缓存键：`"\(store.version)|\(Calendar.current.startOfDay(for: referenceMonth).timeIntervalSince1970)"`。
- 单次命中即可复用：当月/当年/当日有金额票据集合、单遍预分组生成的 `dayRows`（避免此前 `O(31 × n)` 的重复扫描）、`dailyTotals`、`monthlyTotals`、上一日/月/年支出总额（用于 `previousDelta`）及 `memorabiliaCount`。

---

## 5. 演进与最近修补

### 2026-11-26 修补记录
- ✅ 日模式「当日票据」行支持点击推入 `ReceiptDetailView`（商家为空时回退类型名，补充右箭头）。
- ✅ `previousDelta` 与 `totalMemorabiliaCount` 纳入 `StatsCache`，切换维度与重绘不再重复扫描全库。
- ✅ 清理遗留未用的 `DailyBarChartView.swift` 与 `StatsRoute` 枚举（`Previews.swift` 改预览 `StatsTrendCard`）。

### 后续演进方向
- 统计页扩展能力（按需）：周维度 / 自定义区间、预算目标线、按商家或标签 Top 排行、统计报告分享图。
