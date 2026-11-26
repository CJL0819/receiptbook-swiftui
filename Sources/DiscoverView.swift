// SPDX-License-Identifier: MIT
// Copyright (c) 2026
import SwiftUI

/// 第二个 Tab「发现」：真实消费背书的好店种草广场 + 我的满意消费安利 + 想去清单。
/// 当前完全端上运行（本地演示广场流 + 本地 JSON 持久化），并预留 `DiscoverFeedProvider` 便于未来接入社区后端。
struct DiscoverView: View {
    @EnvironmentObject private var receiptStore: ReceiptStore
    @EnvironmentObject private var discoverStore: DiscoverStore
    @EnvironmentObject private var appState: AppState

    @State private var segment: DiscoverSegment = .feed
    @State private var selectedCategory: DiscoverCategory?
    @State private var selectedCity: String?
    @State private var searchText = ""
    /// 本页自己的搜索态，避免切 Tab 时串状态
    @State private var isSearching = false
    @State private var path = NavigationPath()

    private struct ComposerRequest: Identifiable {
        let id = UUID()
        let receipt: Receipt?
    }

    @State private var composerRequest: ComposerRequest?
    @State private var showWishlistComposer = false
    @State private var sharePost: DiscoverPost?

    // MARK: - 过滤数据

    private var keyword: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filteredFeed: [DiscoverPost] {
        discoverStore.feedPosts.filter { post in
            if let selectedCategory, post.category != selectedCategory { return false }
            if let selectedCity, post.city != selectedCity { return false }
            if !keyword.isEmpty {
                return matchesKeyword(post)
            }
            return true
        }
    }

    private var filteredMyPosts: [DiscoverPost] {
        guard !keyword.isEmpty else { return discoverStore.myPosts }
        return discoverStore.myPosts.filter(matchesKeyword)
    }

    private var filteredWishlist: [WishlistItem] {
        guard !keyword.isEmpty else { return discoverStore.wishlist }
        return discoverStore.wishlist.filter { item in
            item.title.localizedCaseInsensitiveContains(keyword)
                || item.city.localizedCaseInsensitiveContains(keyword)
                || item.note.localizedCaseInsensitiveContains(keyword)
                || item.category.displayName.localizedCaseInsensitiveContains(keyword)
        }
    }

    /// 最近有金额且尚未写过安利的消费，供「我的安利」顶部一键生成推荐。
    private var quickPickReceipts: [Receipt] {
        let used = discoverStore.recommendedReceiptIDs
        return receiptStore.receipts
            .filter { $0.amount != nil && !used.contains($0.id) }
            .prefix(8)
            .map { $0 }
    }

    private func matchesKeyword(_ post: DiscoverPost) -> Bool {
        post.title.localizedCaseInsensitiveContains(keyword)
            || post.summary.localizedCaseInsensitiveContains(keyword)
            || post.city.localizedCaseInsensitiveContains(keyword)
            || (post.address?.localizedCaseInsensitiveContains(keyword) ?? false)
            || post.category.displayName.localizedCaseInsensitiveContains(keyword)
            || post.highlights.contains { $0.localizedCaseInsensitiveContains(keyword) }
    }

    // MARK: - 主体

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                // 分段控件固定在滚动区外，避免被 ScrollView 手势吞掉点击
                DiscoverSegmentSwitch(segment: $segment,
                                      wishlistCount: discoverStore.pendingWishlistCount)
                    .padding(.horizontal, DiscoverStyle.gutter)
                    .padding(.top, 6)
                    .padding(.bottom, 8)
                    .background(DiscoverStyle.pageBackground)

                Group {
                    switch segment {
                    case .feed: feedContent
                    case .mine: myPostsContent
                    case .wishlist: wishlistContent
                    }
                }
            }
            .background(DiscoverStyle.pageBackground.ignoresSafeArea())
            .navigationTitle("发现")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, isPresented: $isSearching, prompt: "搜好店、城市、标签或心得")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if segment == .wishlist {
                        Button {
                            Haptics.selection()
                            showWishlistComposer = true
                        } label: {
                            Label("记想去", systemImage: "plus")
                        }
                        .accessibilityIdentifier("discover.addWishlist")
                    } else {
                        Button {
                            Haptics.selection()
                            composerRequest = ComposerRequest(receipt: nil)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "square.and.pencil")
                                Text("写安利")
                                    .font(.subheadline.weight(.semibold))
                            }
                        }
                        .accessibilityIdentifier("discover.compose")
                    }
                }
            }
            .navigationDestination(for: DiscoverRoute.self) { route in
                switch route {
                case .detail(let post):
                    DiscoverDetailView(post: post)
                case .receipt(let receipt):
                    ReceiptDetailView(receipt: receipt)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Color.clear.frame(height: isSearching ? 0 : FloatingTabMetrics.reservedHeight)
            }
            .sheet(item: $composerRequest) { request in
                DiscoverComposerSheet(sourceReceipt: request.receipt)
            }
            .sheet(isPresented: $showWishlistComposer) {
                DiscoverWishlistComposerSheet()
            }
            .sheet(item: $sharePost) { post in
                DiscoverShareCardSheet(post: post)
            }
            .onChange(of: isSearching) { _, newValue in
                appState.isSearching = newValue
            }
            .onDisappear {
                isSearching = false
                appState.isSearching = false
            }
        }
    }

    // MARK: - 1. 广场推荐流

    private var feedContent: some View {
        ScrollView {
            LazyVStack(spacing: 14, pinnedViews: [.sectionHeaders]) {
                Section {
                    if filteredFeed.isEmpty {
                        emptyState(symbol: "sparkles",
                                   title: "没有找到相关推荐",
                                   message: "换个品类或城市看看，也可以亲自写一条真实消费安利。",
                                   buttonTitle: hasActiveFilter ? "清除筛选" : "写一条安利") {
                            if hasActiveFilter {
                                withAnimation(.snappy(duration: 0.22)) {
                                    selectedCategory = nil
                                    selectedCity = nil
                                    searchText = ""
                                }
                            } else {
                                composerRequest = ComposerRequest(receipt: nil)
                            }
                        }
                    } else {
                        ForEach(filteredFeed) { post in
                            postLinkCard(post)
                                .padding(.horizontal, DiscoverStyle.gutter)
                        }
                    }
                } header: {
                    DiscoverCategoryBar(selectedCategory: $selectedCategory,
                                        selectedCity: $selectedCity,
                                        cities: discoverStore.availableCities)
                }
            }
            .padding(.bottom, 12)
        }
        .scrollDismissesKeyboard(.immediately)
        .refreshable {
            await discoverStore.refreshFeed()
        }
    }

    private var hasActiveFilter: Bool {
        selectedCategory != nil || selectedCity != nil || !keyword.isEmpty
    }

    // MARK: - 2. 我的安利

    private var myPostsContent: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                if !quickPickReceipts.isEmpty && keyword.isEmpty {
                    quickPickSection
                }

                if filteredMyPosts.isEmpty {
                    emptyState(symbol: "heart.text.square",
                               title: keyword.isEmpty ? "还没有写过消费安利" : "没有找到你的相关安利",
                               message: keyword.isEmpty
                                   ? "挑一笔满意的消费写句评价，既能沉淀私人好店，也能一键导出精美海报卡分享给朋友。"
                                   : "试试更换搜索关键词。",
                               buttonTitle: keyword.isEmpty ? "写第一条安利" : nil) {
                        composerRequest = ComposerRequest(receipt: nil)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("已发布 \(filteredMyPosts.count) 条")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, DiscoverStyle.gutter + 4)

                        ForEach(filteredMyPosts) { post in
                            postLinkCard(post)
                                .padding(.horizontal, DiscoverStyle.gutter)
                        }
                    }
                }
            }
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    /// 顶部快捷通道：从记账记录里挑一笔直接生成安利卡。
    private var quickPickSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("最近消费 · 一键写安利")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("自动带入金额与照片")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, DiscoverStyle.gutter + 4)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(quickPickReceipts) { receipt in
                        Button {
                            Haptics.selection()
                            composerRequest = ComposerRequest(receipt: receipt)
                        } label: {
                            HStack(spacing: 10) {
                                ThumbnailImage(receipt: receipt, maxPixel: 180)
                                    .frame(width: 42, height: 48)
                                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(receipt.merchant.isEmpty ? receipt.type.displayName : receipt.merchant)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    if let amount = receipt.amount {
                                        Text(amount.yuan)
                                            .font(.system(size: 12, weight: .medium, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .frame(maxWidth: 118, alignment: .leading)

                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(Color.accentColor)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(DiscoverStyle.cardBackground,
                                        in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                            .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, DiscoverStyle.gutter)
            }
        }
    }

    // MARK: - 3. 想去清单

    private var wishlistContent: some View {
        let pending = filteredWishlist.filter { !$0.isVisited }
        let visited = filteredWishlist.filter { $0.isVisited }

        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                if filteredWishlist.isEmpty {
                    emptyState(symbol: "bookmark",
                               title: keyword.isEmpty ? "想去清单还是空的" : "没有匹配的想去地点",
                               message: keyword.isEmpty
                                   ? "在广场看到心动的好店点一下「想去」，或点右上角手动记录，下次出行直接翻出来打卡。"
                                   : "换个关键词试试。",
                               buttonTitle: keyword.isEmpty ? "去广场逛逛" : nil) {
                        withAnimation(.snappy(duration: 0.24)) { segment = .feed }
                    }
                } else {
                    HStack {
                        Text("待打卡 \(pending.count) 处 · 已打卡 \(visited.count) 处")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, DiscoverStyle.gutter + 4)

                    if !pending.isEmpty {
                        wishlistGroup(title: "待打卡", items: pending)
                    }
                    if !visited.isEmpty {
                        wishlistGroup(title: "已打卡", items: visited)
                    }
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private func wishlistGroup(title: String, items: [WishlistItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, DiscoverStyle.gutter + 4)

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    wishlistRow(item)
                    if index < items.count - 1 {
                        Divider().padding(.leading, 52).opacity(0.5)
                    }
                }
            }
            .background(DiscoverStyle.cardBackground,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
            .padding(.horizontal, DiscoverStyle.gutter)
        }
    }

    private func wishlistRow(_ item: WishlistItem) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                Haptics.selection()
                withAnimation(.snappy(duration: 0.24)) {
                    discoverStore.toggleVisited(item.id)
                }
            } label: {
                Image(systemName: item.isVisited ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 21))
                    .foregroundStyle(item.isVisited ? Color(uiColor: .systemGreen) : Color.secondary)
                    .padding(.top, 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.isVisited ? "取消已打卡" : "标记已打卡")

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(item.title)
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(item.isVisited ? .secondary : .primary)
                        .strikethrough(item.isVisited)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    if !item.estimatedSpend.isEmpty {
                        Text(item.estimatedSpend)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 6) {
                    Label(item.category.displayName, systemImage: item.category.symbolName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(item.category.tintColor)
                    Text("·")
                        .foregroundStyle(.tertiary)
                    Text(item.city)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }

                if !item.note.isEmpty {
                    Text(item.note)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if let postID = item.postID, let post = discoverStore.post(withID: postID) {
                    path.append(DiscoverRoute.detail(post))
                }
            }

            Button {
                Haptics.delete()
                withAnimation(.snappy(duration: 0.24)) {
                    discoverStore.removeWishlistItem(item.id)
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("移除想去")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    // MARK: - 通用组件

    private func postLinkCard(_ post: DiscoverPost) -> some View {
        DiscoverPostCard(
            post: post,
            isLiked: discoverStore.isLiked(post.id),
            likeCount: discoverStore.displayLikeCount(for: post),
            isWanted: discoverStore.isWanted(post.id),
            wantCount: discoverStore.displayWantCount(for: post),
            onOpen: { path.append(DiscoverRoute.detail(post)) },
            onLike: { discoverStore.toggleLike(post.id) },
            onWant: { discoverStore.toggleWant(for: post) },
            onShare: { sharePost = post }
        )
    }

    private func emptyState(symbol: String,
                            title: String,
                            message: String,
                            buttonTitle: String?,
                            action: @escaping () -> Void) -> some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(.tertiary)
                .padding(.bottom, 2)
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.primary)
            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3.5)
                .frame(maxWidth: 280)

            if let buttonTitle {
                Button {
                    Haptics.selection()
                    action()
                } label: {
                    Text(buttonTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.accentColor, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
        .padding(.horizontal, 24)
    }
}
