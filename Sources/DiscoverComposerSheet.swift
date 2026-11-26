// SPDX-License-Identifier: MIT
// Copyright (c) 2026
import SwiftUI

/// 发布或编辑一条消费安利：支持直接关联本地记账票据，一键带入商家、地点、金额与实拍图。
struct DiscoverComposerSheet: View {
    @EnvironmentObject private var receiptStore: ReceiptStore
    @EnvironmentObject private var discoverStore: DiscoverStore
    @Environment(\.dismiss) private var dismiss

    private let editingPost: DiscoverPost?

    @State private var linkedReceiptID: String?
    @State private var title: String
    @State private var summary: String
    @State private var highlightsText: String
    @State private var category: DiscoverCategory
    @State private var verdict: SpendVerdict
    @State private var city: String
    @State private var address: String
    @State private var amountText: String
    @State private var perCapitaText: String
    @State private var hidesExactAmount: Bool
    @State private var coverTheme: CoverTheme
    @State private var showReceiptPicker = false

    init(sourceReceipt: Receipt? = nil, editing: DiscoverPost? = nil) {
        self.editingPost = editing
        if let editing {
            _linkedReceiptID = State(initialValue: editing.linkedReceiptID)
            _title = State(initialValue: editing.title)
            _summary = State(initialValue: editing.summary)
            _highlightsText = State(initialValue: editing.highlights.joined(separator: ", "))
            _category = State(initialValue: editing.category)
            _verdict = State(initialValue: editing.verdict)
            _city = State(initialValue: editing.city)
            _address = State(initialValue: editing.address ?? "")
            _amountText = State(initialValue: editing.amount.map { String(format: "%.2f", $0) } ?? "")
            _perCapitaText = State(initialValue: editing.perCapita.map { String(format: "%.0f", $0) } ?? "")
            _hidesExactAmount = State(initialValue: editing.hidesExactAmount)
            _coverTheme = State(initialValue: editing.coverTheme)
        } else if let receipt = sourceReceipt {
            let inferred = DiscoverCategory.inferred(from: receipt.type)
            _linkedReceiptID = State(initialValue: receipt.id)
            _title = State(initialValue: receipt.merchant.isEmpty ? receipt.type.displayName : receipt.merchant)
            _summary = State(initialValue: receipt.note)
            _highlightsText = State(initialValue: receipt.tags.joined(separator: ", "))
            _category = State(initialValue: inferred)
            _verdict = State(initialValue: .mustGo)
            _city = State(initialValue: receipt.location ?? "")
            _address = State(initialValue: receipt.address ?? "")
            _amountText = State(initialValue: receipt.amount.map { String(format: "%.2f", $0) } ?? "")
            _perCapitaText = State(initialValue: "")
            _hidesExactAmount = State(initialValue: false)
            _coverTheme = State(initialValue: CoverTheme.defaultTheme(for: inferred))
        } else {
            _linkedReceiptID = State(initialValue: nil)
            _title = State(initialValue: "")
            _summary = State(initialValue: "")
            _highlightsText = State(initialValue: "")
            _category = State(initialValue: .food)
            _verdict = State(initialValue: .mustGo)
            _city = State(initialValue: "")
            _address = State(initialValue: "")
            _amountText = State(initialValue: "")
            _perCapitaText = State(initialValue: "")
            _hidesExactAmount = State(initialValue: false)
            _coverTheme = State(initialValue: .crimsonNight)
        }
    }

    private var linkedReceipt: Receipt? {
        guard let linkedReceiptID else { return nil }
        return receiptStore.receipts.first { $0.id == linkedReceiptID }
    }

    private var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var previewPriceText: String? {
        let parsedAmount = Double(amountText.trimmingCharacters(in: .whitespaces))
        let parsedPerCapita = Double(perCapitaText.trimmingCharacters(in: .whitespaces))
        let dummy = DiscoverPost(title: "", summary: "", category: category, city: "",
                                 amount: parsedAmount, perCapita: parsedPerCapita,
                                 hidesExactAmount: hidesExactAmount)
        return dummy.priceDisplayText
    }

    var body: some View {
        NavigationStack {
            Form {
                receiptLinkSection
                verdictAndCategorySection
                basicInfoSection
                spendSection
                reviewSection
                if linkedReceipt?.pageCount ?? 0 == 0 {
                    themeSection
                }
            }
            .navigationTitle(editingPost == nil ? "写一条安利" : "编辑安利")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(editingPost == nil ? "发布" : "保存") {
                        submit()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSubmit)
                    .accessibilityIdentifier("discover.composer.submit")
                }
            }
            .sheet(isPresented: $showReceiptPicker) {
                ReceiptLinkPickerSheet(selectedID: linkedReceiptID) { picked in
                    applyReceipt(picked)
                }
            }
        }
    }

    // MARK: - 表单分区

    private var receiptLinkSection: some View {
        Section {
            if let receipt = linkedReceipt {
                HStack(spacing: 12) {
                    ThumbnailImage(receipt: receipt, maxPixel: 200)
                        .frame(width: 44, height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Text(receipt.merchant.isEmpty ? receipt.type.displayName : receipt.merchant)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                            DiscoverVerifiedBadge()
                        }
                        if let amount = receipt.amount {
                            Text("原账单实付 \(amount.yuan)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    Button("更换") { showReceiptPicker = true }
                        .font(.footnote)
                }

                Button("取消关联票据", role: .destructive) {
                    linkedReceiptID = nil
                }
                .font(.footnote)
            } else {
                Button {
                    showReceiptPicker = true
                } label: {
                    Label("从我的记账票据挑选（自动带入图与金额）", systemImage: "doc.text.magnifyingglass")
                }
            }
        } header: {
            Text("关联消费凭证（可选）")
        } footer: {
            Text("关联已记录的票据后会附带「实付认证」标识，并优先使用票据照片作为封面。")
        }
    }

    private var verdictAndCategorySection: some View {
        Section("口碑与品类") {
            Picker("推荐程度", selection: $verdict) {
                ForEach(SpendVerdict.allCases) { item in
                    Text(item.displayName).tag(item)
                }
            }
            .pickerStyle(.segmented)

            FlowLayout(spacing: 8) {
                ForEach(DiscoverCategory.allCases) { item in
                    let selected = category == item
                    Button {
                        Haptics.selection()
                        category = item
                        if editingPost == nil {
                            coverTheme = CoverTheme.defaultTheme(for: item)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: item.symbolName)
                                .font(.caption)
                            Text(item.displayName)
                                .font(.subheadline)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(selected ? item.tintColor : Color(.tertiarySystemFill), in: Capsule())
                        .foregroundStyle(selected ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var basicInfoSection: some View {
        Section("店名与地点") {
            TextField("店名 / 演出 / 好去处（必填）", text: $title)
                .accessibilityIdentifier("discover.composer.title")
            TextField("城市或商圈（如：北京 · 望京）", text: $city)
            TextField("详细地址（可选）", text: $address)
        }
    }

    private var spendSection: some View {
        Section {
            HStack {
                Text("人均消费")
                Spacer()
                TextField("选填，如 120", text: $perCapitaText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 140)
            }
            HStack {
                Text("实付总额")
                Spacer()
                TextField("选填，如 360.00", text: $amountText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 140)
            }
            Toggle("隐私脱敏（仅展示价格区间）", isOn: $hidesExactAmount)
        } header: {
            Text("消费参考")
        } footer: {
            if let preview = previewPriceText {
                Text("卡片上将展示为：\(preview)")
            } else {
                Text("不填消费金额也可以发布纯地点推荐。")
            }
        }
    }

    private var reviewSection: some View {
        Section {
            TextField("写写为什么推荐（或为什么避雷）、必点项目、排队建议…", text: $summary, axis: .vertical)
                .lineLimit(4...8)
                .accessibilityIdentifier("discover.composer.summary")

            TextField("亮点标签（逗号分隔，如：必点红烧肉, 提前订位）", text: $highlightsText)
        } header: {
            Text("真实体验与亮点")
        }
    }

    private var themeSection: some View {
        Section("画报封面色调") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(CoverTheme.allCases) { theme in
                        let selected = coverTheme == theme
                        Button {
                            Haptics.selection()
                            coverTheme = theme
                        } label: {
                            VStack(spacing: 5) {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(LinearGradient(colors: theme.colors,
                                                         startPoint: .topLeading,
                                                         endPoint: .bottomTrailing))
                                    .frame(width: 54, height: 34)
                                    .overlay {
                                        if selected {
                                            Image(systemName: "checkmark")
                                                .font(.caption.bold())
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 2)
                                    }
                                Text(theme.title)
                                    .font(.caption2)
                                    .foregroundStyle(selected ? .primary : .secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: - 逻辑

    private func applyReceipt(_ receipt: Receipt) {
        linkedReceiptID = receipt.id
        if title.trimmingCharacters(in: .whitespaces).isEmpty {
            title = receipt.merchant.isEmpty ? receipt.type.displayName : receipt.merchant
        }
        if city.trimmingCharacters(in: .whitespaces).isEmpty, let loc = receipt.location {
            city = loc
        }
        if address.trimmingCharacters(in: .whitespaces).isEmpty, let addr = receipt.address {
            address = addr
        }
        if amountText.trimmingCharacters(in: .whitespaces).isEmpty, let amount = receipt.amount {
            amountText = String(format: "%.2f", amount)
        }
        if highlightsText.trimmingCharacters(in: .whitespaces).isEmpty, !receipt.tags.isEmpty {
            highlightsText = receipt.tags.joined(separator: ", ")
        }
        if summary.trimmingCharacters(in: .whitespaces).isEmpty, !receipt.note.isEmpty {
            summary = receipt.note
        }
        let inferred = DiscoverCategory.inferred(from: receipt.type)
        category = inferred
        coverTheme = CoverTheme.defaultTheme(for: inferred)
    }

    private func submit() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSummary = summary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, !trimmedSummary.isEmpty else { return }

        let trimmedCity = city.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let parsedAmount = Double(amountText.trimmingCharacters(in: .whitespaces))
        let parsedPerCapita = Double(perCapitaText.trimmingCharacters(in: .whitespaces))

        let post = DiscoverPost(
            id: editingPost?.id ?? UUID().uuidString,
            title: trimmedTitle,
            summary: trimmedSummary,
            highlights: highlightsText.parsedTags,
            category: category,
            verdict: verdict,
            city: trimmedCity.isEmpty ? "同城" : trimmedCity,
            address: trimmedAddress.isEmpty ? nil : trimmedAddress,
            amount: parsedAmount,
            perCapita: parsedPerCapita,
            hidesExactAmount: hidesExactAmount,
            linkedReceiptID: linkedReceiptID,
            isVerifiedSpend: linkedReceiptID != nil || (parsedAmount ?? 0) > 0,
            authorName: editingPost?.authorName ?? "我",
            authorBadge: editingPost?.authorBadge,
            isMine: true,
            createdAt: editingPost?.createdAt ?? Date(),
            likeCount: editingPost?.likeCount ?? 0,
            wantCount: editingPost?.wantCount ?? 0,
            coverTheme: coverTheme
        )

        if editingPost != nil {
            discoverStore.update(post)
        } else {
            discoverStore.publish(post)
        }
        Haptics.done()
        dismiss()
    }
}

// MARK: - 挑选记账票据弹窗

private struct ReceiptLinkPickerSheet: View {
    let selectedID: String?
    let onPick: (Receipt) -> Void

    @EnvironmentObject private var receiptStore: ReceiptStore
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var candidates: [Receipt] {
        let all = receiptStore.receipts
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return Array(all.prefix(80)) }
        return all.filter {
            $0.merchant.localizedCaseInsensitiveContains(keyword)
                || $0.note.localizedCaseInsensitiveContains(keyword)
                || ($0.location?.localizedCaseInsensitiveContains(keyword) ?? false)
                || $0.type.displayName.localizedCaseInsensitiveContains(keyword)
        }
    }

    var body: some View {
        NavigationStack {
            List(candidates) { receipt in
                Button {
                    Haptics.selection()
                    onPick(receipt)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        ThumbnailImage(receipt: receipt, maxPixel: 180)
                            .frame(width: 40, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        VStack(alignment: .leading, spacing: 3) {
                            Text(receipt.merchant.isEmpty ? receipt.type.displayName : receipt.merchant)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            HStack(spacing: 6) {
                                Text(receipt.type.displayName)
                                if let place = receipt.location, !place.isEmpty {
                                    Text("·")
                                    Text(place)
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        }

                        Spacer()

                        if let amount = receipt.amount {
                            Text(amount.yuan)
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                        }

                        if receipt.id == selectedID {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .searchable(text: $searchText, prompt: "搜索商家、地点或备注")
            .navigationTitle("选择消费票据")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}

// MARK: - 手动添加想去清单

struct DiscoverWishlistComposerSheet: View {
    @EnvironmentObject private var discoverStore: DiscoverStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var city = ""
    @State private var address = ""
    @State private var category: DiscoverCategory = .food
    @State private var estimatedSpend = ""
    @State private var note = ""

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("想去哪里") {
                    TextField("店名 / 展览 / 目的地（必填）", text: $title)
                    TextField("城市（如：成都）", text: $city)
                    TextField("详细地址（可选）", text: $address)
                }

                Section("品类与预算") {
                    Picker("品类", selection: $category) {
                        ForEach(DiscoverCategory.allCases) { item in
                            Label(item.displayName, systemImage: item.symbolName).tag(item)
                        }
                    }
                    TextField("人均/预算参考（可选，如：人均 ¥120）", text: $estimatedSpend)
                }

                Section("种草备注") {
                    TextField("记录朋友推荐的菜品、避坑提醒或想去的季节…", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("记一个想去")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("加入想去") {
                        save()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }
        let trimmedCity = city.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let item = WishlistItem(
            title: trimmedTitle,
            city: trimmedCity.isEmpty ? "待定" : trimmedCity,
            address: trimmedAddress.isEmpty ? nil : trimmedAddress,
            category: category,
            estimatedSpend: estimatedSpend.trimmingCharacters(in: .whitespacesAndNewlines),
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        discoverStore.addWishlistItem(item)
        Haptics.done()
        dismiss()
    }
}
