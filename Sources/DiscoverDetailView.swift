// SPDX-License-Identifier: MIT
// Copyright (c) 2026
import SwiftUI
import UIKit

/// 发现推荐详情页：展示完整图文、消费参考、关联原始票据入口、点赞/想去与一键导出分享卡。
struct DiscoverDetailView: View {
    let post: DiscoverPost

    @EnvironmentObject private var receiptStore: ReceiptStore
    @EnvironmentObject private var discoverStore: DiscoverStore
    @Environment(\.dismiss) private var dismiss

    @State private var receiptImages: [UIImage] = []
    @State private var pageIndex: Int?
    @State private var viewerItem: ImageViewerItem?
    @State private var showShareCard = false
    @State private var showEditor = false
    @State private var showDeleteConfirm = false

    private var live: DiscoverPost {
        discoverStore.post(withID: post.id) ?? post
    }

    private var linkedReceipt: Receipt? {
        guard let receiptID = live.linkedReceiptID else { return nil }
        return receiptStore.receipts.first { $0.id == receiptID }
    }

    private var isLiked: Bool { discoverStore.isLiked(live.id) }
    private var likeCount: Int { discoverStore.displayLikeCount(for: live) }
    private var isWanted: Bool { discoverStore.isWanted(live.id) }
    private var wantCount: Int { discoverStore.displayWantCount(for: live) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                mediaHeader

                VStack(alignment: .leading, spacing: 14) {
                    authorAndBadges

                    Text(live.title)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    infoCard

                    VStack(alignment: .leading, spacing: 10) {
                        Text("真实体验")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(live.summary)
                            .font(.system(size: 16))
                            .foregroundStyle(.primary)
                            .lineSpacing(6)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(DiscoverStyle.cardBackground,
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    if !live.highlights.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("亮点与提示")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                            FlowLayout(spacing: 8) {
                                ForEach(live.highlights, id: \.self) { tag in
                                    Text("#\(tag)")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(.primary)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 6)
                                        .background(DiscoverStyle.cardBackground, in: Capsule())
                                        .overlay {
                                            Capsule().strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.8)
                                        }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, DiscoverStyle.gutter)
            }
            .padding(.bottom, 24)
        }
        .background(DiscoverStyle.pageBackground.ignoresSafeArea())
        .navigationTitle("推荐详情")
        .navigationBarTitleDisplayMode(.inline)
        .hidesFloatingTabBar()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomActionBar
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    Haptics.selection()
                    showShareCard = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("生成分享卡")

                if live.isMine {
                    Menu {
                        Button {
                            showEditor = true
                        } label: {
                            Label("编辑安利", systemImage: "square.and.pencil")
                        }
                        Divider()
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .sheet(isPresented: $showShareCard) {
            DiscoverShareCardSheet(post: live)
        }
        .sheet(isPresented: $showEditor) {
            DiscoverComposerSheet(editing: live)
        }
        .fullScreenCover(item: $viewerItem) { item in
            FullScreenImageView(images: item.images, startIndex: item.startIndex)
        }
        .confirmationDialog("删除这条安利？", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                Haptics.delete()
                discoverStore.deleteMyPost(live.id)
                dismiss()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("只会删除推荐内容，关联的原始记账票据不会被删除。")
        }
        .task(id: "\(live.linkedReceiptID ?? "none")-\(receiptStore.version)") {
            await loadReceiptImages()
        }
    }

    // MARK: - 顶部媒体

    @ViewBuilder
    private var mediaHeader: some View {
        if !receiptImages.isEmpty {
            ZStack(alignment: .bottom) {
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 0) {
                        ForEach(receiptImages.indices, id: \.self) { index in
                            Image(uiImage: receiptImages[index])
                                .resizable()
                                .scaledToFit()
                                .containerRelativeFrame(.horizontal)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    viewerItem = ImageViewerItem(images: receiptImages, startIndex: index)
                                }
                                .id(index)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $pageIndex)
                .scrollIndicators(.hidden)
                .frame(height: 280)
                .background(DiscoverStyle.cardBackground)

                if receiptImages.count > 1 {
                    HStack(spacing: 6) {
                        ForEach(receiptImages.indices, id: \.self) { index in
                            Circle()
                                .fill(index == (pageIndex ?? 0) ? Color.white : Color.white.opacity(0.4))
                                .frame(width: 6, height: 6)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.4), in: Capsule())
                    .padding(.bottom, 10)
                }
            }
        } else {
            DiscoverCoverArtwork(post: live)
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal, DiscoverStyle.gutter)
                .padding(.top, 8)
        }
    }

    private var authorAndBadges: some View {
        HStack(spacing: 8) {
            DiscoverVerdictPill(verdict: live.verdict, compact: false)

            if live.isVerifiedSpend {
                DiscoverVerifiedBadge()
            }

            Spacer()

            Text("\(live.authorName) · \(DiscoverDate.relativeString(for: live.createdAt))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var infoCard: some View {
        VStack(spacing: 0) {
            if let price = live.priceDisplayText {
                infoRow(icon: "yensign.circle.fill",
                        tint: Color(uiColor: .systemOrange),
                        label: "消费参考",
                        value: price,
                        badge: live.hidesExactAmount ? "已脱敏" : nil)
                Divider().padding(.leading, 44).opacity(0.5)
            }

            infoRow(icon: "mappin.circle.fill",
                    tint: Color(uiColor: .systemTeal),
                    label: "地点",
                    value: live.address.flatMap { $0.isEmpty ? nil : "\(live.locationDisplayText) · \($0)" } ?? live.locationDisplayText,
                    badge: nil)

            if let receipt = linkedReceipt {
                Divider().padding(.leading, 44).opacity(0.5)
                NavigationLink(value: DiscoverRoute.receipt(receipt)) {
                    HStack(spacing: 12) {
                        Image(systemName: "doc.text.image.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Color.accentColor)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("关联消费票据")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("点击查看原账单与全部小票页（\(receipt.pageCount) 页）")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Color.accentColor)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .background(DiscoverStyle.cardBackground,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func infoRow(icon: String, tint: Color, label: String, value: String, badge: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(tint)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let badge {
                        Text(badge)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(Color(.tertiarySystemFill), in: Capsule())
                    }
                }
                Text(value)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
    }

    // MARK: - 底部操作栏

    private var bottomActionBar: some View {
        HStack(spacing: 10) {
            Button {
                Haptics.selection()
                discoverStore.toggleLike(live.id)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                    Text(likeCount > 0 ? "\(likeCount)" : "有用")
                        .monospacedDigit()
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isLiked ? Color(uiColor: .systemPink) : .primary)
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(DiscoverStyle.cardBackground, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.8)
                }
            }
            .buttonStyle(.plain)

            Button {
                Haptics.selection()
                discoverStore.toggleWant(for: live)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: isWanted ? "bookmark.fill" : "bookmark")
                    Text(isWanted ? "已想去" : "想去")
                    if wantCount > 0 {
                        Text("\(wantCount)")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .opacity(0.8)
                    }
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isWanted ? .white : Color.accentColor)
                .padding(.horizontal, 16)
                .frame(height: 44)
                .background(isWanted ? Color.accentColor : Color.accentColor.opacity(0.14), in: Capsule())
            }
            .buttonStyle(.plain)

            Button {
                Haptics.selection()
                showShareCard = true
            } label: {
                Label("分享卡片", systemImage: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Color.accentColor, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private func loadReceiptImages() async {
        guard let receipt = linkedReceipt, receipt.pageCount > 0 else {
            receiptImages = []
            return
        }
        var loaded: [UIImage] = []
        for page in 0..<receipt.pageCount {
            if let img = await receiptStore.loadPreviewImage(for: receipt, page: page, maxPixel: 1600) {
                loaded.append(img)
            }
        }
        guard !Task.isCancelled else { return }
        receiptImages = loaded
        pageIndex = loaded.isEmpty ? nil : 0
    }
}
