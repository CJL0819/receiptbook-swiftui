# 小票收纳（ReceiptBook SwiftUI）· 文档中心

> 最后更新：2026-11-26 · 部署目标：iOS 17.0+ · Swift 5.9 / SwiftUI

本目录用于集中沉淀项目的**整体架构、功能模块文档、里程碑进度、技术实验与踩坑记录**，随开发迭代阶段性维护。

---

## 文档索引

### 一、项目总览与演进

| 文档 | 内容说明 | 状态 |
|---|---|---|
| [architecture.md](architecture.md) | 项目总览：产品定位、工程结构、模块地图、状态流与全局层级、存储/缓存/测试/CI 体系 | 持续维护 |
| [milestones.md](milestones.md) | 里程碑与路线图：已完成阶段复盘、模块成熟度矩阵、近期修复项与中长期规划 | 持续维护 |
| [pitfalls.md](pitfalls.md) | 踩坑记录：手势、动画、布局导航、大数据量性能、系统集成的真实踩坑与解法，及待修复隐患 | 持续维护 |

### 二、功能模块文档

| 模块 | 文档 | 当前阶段 |
|---|---|---|
| 记账首页（列表 / 筛选 / 左滑删除 / 撤销 / 批量编辑） | [modules/accounting-home.md](modules/accounting-home.md) | 核心体验已完善，进入维护期 |
| 统计页（日/月/年维度 / Hero 折线 / 分类构成 / 趋势图 / 下钻） | [modules/stats.md](modules/stats.md) | 核心体验已完善，进入维护期 |
| 收藏馆（现代画廊 v2 / 筛选 / 搜索 / 专题 / 详情） | [collection-design.md](collection-design.md) | v2 已完善，已对齐异步缩略图与令牌 TabBar 隐藏 |
| 旅游导图（MapKit 分天路线 / 编号标记 / 时间轴联动） | [travel-map-design.md](travel-map-design.md) | 设计稿 v1.0 + 静态示例原型，待进入 M1/M2 真实交互开发 |

> 扫描/添加表单、票据详情页、备份/恢复与桌面小组件目前体量较轻，概览已收录于 [architecture.md](architecture.md)；后续单独改版或扩展时，按同样规范在 `docs/modules/` 下新增模块文档即可。

### 三、专题实验与方案备忘

| 文档 | 内容说明 |
|---|---|
| [performance-experiments.md](performance-experiments.md) | 2000 条大数据量压测结论：`LazyVStack` vs `List`（UICollectionView）与 `drawingGroup()` 实测数据与卡点 |
| [swipe-delete-variants.md](swipe-delete-variants.md) | 左滑红色删除区两种实现对比（拉伸式 vs 固定尺寸滑入式 `swipe-slide-variant`） |

---

## 阶段性维护约定

为避免文档与代码脱节，建议在以下节点做轻量同步：

1. **新模块落地或大改版后**：在 `docs/modules/` 新建或更新对应模块文档，记录核心交互、关键数据结构、边界条件与已知不足。
2. **每个阶段/里程碑收口时**：更新 [milestones.md](milestones.md) 中的模块状态表、已完成里程碑与下一阶段目标；若文件结构或启动参数变化，同步 [architecture.md](architecture.md) 与根目录 `README.md`。
3. **遇到非显然的 SwiftUI / iOS 坑点或完成性能/手势调研时**：将「现象 → 根因 → 方案 → 代码位置」补进 [pitfalls.md](pitfalls.md)（复杂实验单开专题文档并在本索引登记）。
4. **每次新增 `.swift` 文件后**：记得运行 `make gen` 重新生成 `ReceiptBook.xcodeproj`，并将核心文件职责补入 [architecture.md](architecture.md)。
