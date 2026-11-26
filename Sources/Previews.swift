// SPDX-License-Identifier: MIT
// Copyright (c) 2026
//
// SwiftUI 预览（只在 Debug 编译，不进 Release 包）。
// 打开方式：Xcode 里按 ⌥⌘↩ 显示 Canvas，或在文件里选中某个 #Preview 单独运行。
//
// 说明：预览用独立临时目录 + MockData 生成的示例数据（含小票图片），
// 不会读写模拟器里真实 App 的 Documents，随便点、随便删都不影响你的数据。

#if DEBUG
import SwiftUI

// MARK: - 预览环境

private enum PreviewEnv {
    /// static let：整个预览进程只建一次，避免每次刷新重置状态
    static let sample: ReceiptStore = {
        let store = ReceiptStore.preview([])
        MockData.seed(into: store)      // 含真实绘制的小票图片
        return store
    }()
    static let empty = ReceiptStore.preview([])

    /// 详情页预览用：优先挑一张纪念收藏
    static var detailReceipt: Receipt {
        sample.receipts.first { $0.amount == nil }
            ?? sample.receipts.first
            ?? Receipt(type: .receipt, amount: nil)
    }
}

// MARK: - 整页预览

#Preview("① 整体 · 四 Tab") {
    RootView()
        .environmentObject(PreviewEnv.sample)
        .environmentObject(AppState())
}

#Preview("② 记账列表") {
    NavigationStack { ReceiptListView() }
        .environmentObject(PreviewEnv.sample)
        .environmentObject(AppState())
}

#Preview("③ 记账列表 · 空数据") {
    NavigationStack { ReceiptListView() }
        .environmentObject(PreviewEnv.empty)
        .environmentObject(AppState())
}

#Preview("④ 收藏馆") {
    CollectionView()
        .environmentObject(PreviewEnv.sample)
        .environmentObject(AppState())
}

#Preview("⑤ 统计 · 月") {
    NavigationStack { StatsView() }
        .environmentObject(PreviewEnv.sample)
        .environmentObject(AppState())
}

#Preview("⑥ 票据详情 · 纪念收藏") {
    NavigationStack {
        ReceiptDetailView(receipt: PreviewEnv.detailReceipt)
    }
    .environmentObject(PreviewEnv.sample)
    .environmentObject(AppState())
}

#Preview("⑦ 添加票据 · 标准表单") {
    NavigationStack { AddReceiptView() }
        .environmentObject(PreviewEnv.sample)
        .environmentObject(AppState())
}

#Preview("⑧ 添加票据 · 拍照优先 B") {
    NavigationStack { AddReceiptViewB() }
        .environmentObject(PreviewEnv.sample)
        .environmentObject(AppState())
}

#Preview("⑨ 旅行导图") {
    TravelMapView(plan: .sample)
}

// MARK: - 组件预览（调 UI 时最常用）

#Preview("⑩ 列表行") {
    ScrollView {
        LazyVStack(spacing: 0) {
            ForEach(PreviewEnv.sample.receipts) { receipt in
                ReceiptRow(receipt: receipt)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
            }
        }
        .padding(.vertical, 6)
    }
    .background(Color(.systemGroupedBackground))
    .environmentObject(PreviewEnv.sample)
}

#Preview("⑪ 收藏网格") {
    NavigationStack {
        ScrollView {
            CollectionGrid(entries: Array(CollectionCatalog(receipts: PreviewEnv.sample.receipts).entries.prefix(6)))
                .padding(.vertical, 26)
        }
        .background(CollectionColor.background)
        .navigationDestination(for: CollectionRoute.self) { route in
            switch route {
            case .detail(let receipt): CollectionDetailView(receipt: receipt)
            case .album(let tag): CollectionAlbumView(tag: tag)
            }
        }
    }
    .environmentObject(PreviewEnv.sample)
    .environmentObject(AppState())
}

private struct CapsulePickersPreview: View {
    @State private var type: ReceiptType = .flight
    @State private var mood: Mood? = .calm

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("类型（可换行）").font(.caption).foregroundStyle(.secondary)
            TypeCapsulePicker(selection: $type)
            Text("心情（再点一次取消）").font(.caption).foregroundStyle(.secondary)
            MoodCapsulePicker(selection: $mood)
        }
        .padding()
    }
}

#Preview("⑫ 类型 / 心情胶囊") {
    CapsulePickersPreview()
}

#Preview("⑬ 统计 · 趋势柱状图") {
    StatsTrendCard(
        title: "本期间走势",
        subtitle: "最高 ¥375.00",
        points: (1...31).map { day in
            StatsTrendPoint(id: day,
                            label: (day == 1 || day % 5 == 0) ? "\(day)" : "",
                            value: day % 5 == 0 ? Double(day) * 12.5 : 0,
                            isHighlighted: day == 15)
        },
        onSelect: { _ in }
    )
    .padding()
    .background(StatsStyle.pageBackground)
}

// MARK: - 收藏馆

private struct CollectionFilterPreview: View {
    @State private var filter = CollectionFilter()

    var body: some View {
        CollectionFilterSheet(filter: $filter,
                              catalog: CollectionCatalog(receipts: PreviewEnv.sample.receipts)) {}
    }
}

#Preview("⑭ 收藏 · 筛选") {
    CollectionFilterPreview()
}

#Preview("⑮ 收藏 · 专题") {
    NavigationStack {
        CollectionAlbumView(tag: "旅行")
            .navigationDestination(for: CollectionRoute.self) { route in
                switch route {
                case .detail(let receipt): CollectionDetailView(receipt: receipt)
                case .album(let tag): CollectionAlbumView(tag: tag)
                }
            }
    }
    .environmentObject(PreviewEnv.sample)
    .environmentObject(AppState())
}

#Preview("⑯ 收藏 · 详情") {
    NavigationStack {
        CollectionDetailView(receipt: PreviewEnv.detailReceipt)
    }
    .environmentObject(PreviewEnv.sample)
    .environmentObject(AppState())
}

#Preview("⑰ 收藏馆 · 空数据") {
    CollectionView()
        .environmentObject(PreviewEnv.empty)
        .environmentObject(AppState())
}
#endif
