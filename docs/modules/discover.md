# 功能模块文档 · 发现（真实消费种草与想去清单）

> 状态：v1 已重构落地（2026-11-26，替代原「收藏馆」Tab） · 纯端上运行，无后端依赖，已预留 `DiscoverFeedProvider` 社区扩展协议

---

## 1. 模块定位与覆盖文件

第二个 Tab 由原本依赖「金额留空」的「收藏馆」重构为**「发现」**——围绕**「真实消费背书的满意体验与好店推荐」**组织，解决旧版把「有金额消费」与「值得纪念/推荐的好体验」强行割裂的问题。

当前完全在本地离线运行（`Documents/discover.json`），零后端成本即可形成完整闭环：**浏览广场精选 → 收藏进「想去」清单 → 从真实记账一键写成「我的安利」 → 导出高清海报卡片分享到微信 / 小红书**；未来若引入社区后端（CloudKit / Supabase / 自建服务），只需新增实现 `DiscoverFeedProvider` 协议即可平滑切换，无需重构 UI。

| 文件 | 职责 |
|---|---|
| `Sources/DiscoverModels.swift` | 核心模型：`DiscoverSegment`、`DiscoverCategory`、`SpendVerdict`、`CoverTheme`、`DiscoverPost`、`WishlistItem`、协议 `DiscoverFeedProvider` 与本地演示流 `LocalSampleFeedProvider` |
| `Sources/DiscoverStore.swift` | `ObservableObject` 单例状态中心：本地持久化我的安利 / 点赞集合 / 想去清单，合并广场流、城市筛选统计、已推荐票据去重与异步刷新钩子 |
| `Sources/DiscoverView.swift` | 发现主容器：固定三段切换（`广场` / `我的安利` / `想去`）、独立搜索态、品类+城市筛选、「最近消费一键写安利」快捷条、想去待打卡/已打卡分组 |
| `Sources/DiscoverComponents.swift` | UI 组件：`DiscoverSegmentSwitch`、`DiscoverCategoryBar`、`DiscoverPostCard`、`DiscoverPostCover`（异步关联实拍图或编辑风主题封面）、`DiscoverCoverArtwork`、`DiscoverVerdictPill`、`DiscoverVerifiedBadge` |
| `Sources/DiscoverDetailView.swift` | 推荐详情页：多页关联小票实拍翻页看图、消费参考与脱敏标识、地点与关联原始账单跳转、底部点赞/想去/分享卡操作栏、作者编辑与删除 |
| `Sources/DiscoverComposerSheet.swift` | 发布/编辑消费安利表单（支持从记账票据挑选并自动回填、口碑与品类选择、隐私脱敏实时预览、画报色调选择）+ 手动添加「想去」弹窗 |
| `Sources/DiscoverShareCardSheet.swift` | 精美种草分享海报页（浅色/深色画报切换、临时脱敏开关、`ImageRenderer` 3x 导出高清图并拉起系统 `ShareSheet`） |

---

## 2. 三段核心结构

```text
DiscoverView（NavigationStack）
├── 固定顶部 DiscoverSegmentSwitch（位于 ScrollView 外，防手势冲突）
│   ├── 广场       → DiscoverCategoryBar（品类胶囊 + 城市菜单）+ 推荐卡片流（合并我的安利与广场精选）
│   ├── 我的安利   → 「最近消费 · 一键写安利」横向快捷卡 + 已发布的安利列表
│   └── 想去       → 待打卡 / 已打卡分组清单（勾选打卡、移除、点击回看原帖、支持手动添加）
└── 全局入口
    ├── 右上角「写安利 / 记想去」
    └── Tab 1 `ReceiptDetailView` 底部「写成消费安利」直达入口
```

---

## 3. 核心能力与设计亮点

1. **打通 Tab 1 记账，不再用「金额留空」割裂**：
   - 既可在「我的安利」顶部横向条直接点选最近有金额消费一键写安利，也可在任意票据详情页点「写成消费安利」，自动带入商家、地点、地址、金额、标签与票据照片。
   - 关联本地票据后自动附带**「实付认证」**标识，并可在推荐详情一键跳回 `ReceiptDetailView` 查看原账单与全部小票页。
2. **消费隐私脱敏**：
   - 发布时与导出分享卡时均支持开启**「隐私脱敏」**，自动将精确金额转换为区间（`¥50 内` / `¥50–100` / `¥100–200` / `¥200–500` / `¥500–1000` / `¥1000+`），发朋友圈/小红书不暴露账单细节。
3. **无后端也有真实传播价值（种草海报卡）**：
   - `DiscoverShareCardSheet` 内置浅色/深色两款编辑风画报模板，使用 `ImageRenderer` 3 倍清晰度渲染为图片直接分享。
4. **无实拍图也体面（编辑风画报封面）**：
   - 关联票据有图时走 `ReceiptStore.loadPreviewImage` 后台异步降采样展示真实照片；无图或广场精选卡片自动渲染 6 套渐变主题 `DiscoverCoverArtwork`。
5. **交互细节复用项目既有沉淀**：
   - `DiscoverPostCard` 将卡片主体点击与底部点赞/想去/分享按钮解耦，杜绝嵌套按钮与无障碍树合并问题；
   - `DiscoverComposerSheet` 使用 `.sheet(item: $composerRequest)` 避免首次打开捕获旧状态；
   - 推荐详情页使用统一令牌 `.hidesFloatingTabBar()` 收起悬浮 TabBar；搜索态 `isSearching` 按 Tab 独立维护。

---

## 4. 数据持久化与未来演进

- **本地文件**：`Documents/discover.json`（原子写入，包含 `myPosts`、`likedPostIDs`、`wishlist`）。
- **与旧数据兼容**：`Receipt.amount: Double?` 保持完全兼容，原有无金额票据不受影响。
- **未来演进方向**：
  1. **联动 Tab 3「旅行导图」**：将「想去」清单按城市一键导入行程规划。
  2. **按商家聚合口碑**：汇总多次去过的同一家店的历次消费与人均变化。
  3. **可选接入社区后端**：实现 `DiscoverFeedProvider`（如 CloudKit / Supabase）即可开放真实用户发帖、关注与同城榜单。
