// SPDX-License-Identifier: MIT
// Copyright (c) 2026
import Foundation
import Combine

/// 发现页的本地持久化快照：我的安利、点赞集合与想去清单。
private struct DiscoverSnapshot: Codable {
    var version: Int = 1
    var myPosts: [DiscoverPost] = []
    var likedPostIDs: [String] = []
    var wishlist: [WishlistItem] = []
}

/// 发现页状态中心：无后端纯端上运行，通过 `DiscoverFeedProvider` 预留未来接入社区后端的扩展点。
final class DiscoverStore: ObservableObject {
    static let shared = DiscoverStore()

    @Published private(set) var myPosts: [DiscoverPost] = []
    @Published private(set) var communityPosts: [DiscoverPost] = LocalSampleFeedProvider.samplePosts
    @Published private(set) var likedPostIDs: Set<String> = []
    @Published private(set) var wishlist: [WishlistItem] = []

    private let fileURL: URL
    private let feedProvider: DiscoverFeedProvider

    private convenience init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.init(rootURL: docs, feedProvider: LocalSampleFeedProvider())
    }

    init(rootURL: URL, feedProvider: DiscoverFeedProvider = LocalSampleFeedProvider()) {
        self.fileURL = rootURL.appendingPathComponent("discover.json")
        self.feedProvider = feedProvider
        load()
    }

#if DEBUG
    static func preview(myPosts: [DiscoverPost] = [], wishlist: [WishlistItem] = []) -> DiscoverStore {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("ReceiptBookDiscoverPreview-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let store = DiscoverStore(rootURL: root)
        store.myPosts = myPosts
        store.wishlist = wishlist
        return store
    }
#endif

    // MARK: - 汇总查询

    /// 广场推荐流：将自己发布的安利与社区推荐按时间合并展示。
    var feedPosts: [DiscoverPost] {
        (myPosts + communityPosts).sorted { $0.createdAt > $1.createdAt }
    }

    /// 广场中出现的所有城市（按频次排序）。
    var availableCities: [String] {
        var counts: [String: Int] = [:]
        for post in feedPosts {
            let city = post.city.trimmingCharacters(in: .whitespacesAndNewlines)
            if !city.isEmpty { counts[city, default: 0] += 1 }
        }
        return counts
            .sorted {
                if $0.value != $1.value { return $0.value > $1.value }
                return $0.key.localizedStandardCompare($1.key) == .orderedAscending
            }
            .map(\.key)
    }

    /// 已被推荐过的本地票据 ID 集合，用于「最近消费快捷写安利」去重。
    var recommendedReceiptIDs: Set<String> {
        Set(myPosts.compactMap(\.linkedReceiptID))
    }

    func post(withID id: String) -> DiscoverPost? {
        myPosts.first { $0.id == id } ?? communityPosts.first { $0.id == id }
    }

    func isLiked(_ postID: String) -> Bool {
        likedPostIDs.contains(postID)
    }

    func displayLikeCount(for post: DiscoverPost) -> Int {
        post.likeCount + (likedPostIDs.contains(post.id) ? 1 : 0)
    }

    func isWanted(_ postID: String) -> Bool {
        wishlist.contains { $0.postID == postID }
    }

    func displayWantCount(for post: DiscoverPost) -> Int {
        post.wantCount + (isWanted(post.id) ? 1 : 0)
    }

    var pendingWishlistCount: Int {
        wishlist.filter { !$0.isVisited }.count
    }

    // MARK: - 广场刷新（预留异步拉取钩子）

    @MainActor
    func refreshFeed() async {
        let fetched = await feedProvider.loadCommunityPosts()
        communityPosts = fetched
    }

    // MARK: - 我的安利（增删改）

    func publish(_ post: DiscoverPost) {
        var item = post
        item.isMine = true
        myPosts.insert(item, at: 0)
        myPosts.sort { $0.createdAt > $1.createdAt }
        persist()
    }

    func update(_ post: DiscoverPost) {
        guard let index = myPosts.firstIndex(where: { $0.id == post.id }) else {
            publish(post)
            return
        }
        myPosts[index] = post
        myPosts.sort { $0.createdAt > $1.createdAt }
        persist()
    }

    func deleteMyPost(_ id: String) {
        myPosts.removeAll { $0.id == id }
        likedPostIDs.remove(id)
        wishlist.removeAll { $0.postID == id }
        persist()
    }

    // MARK: - 点赞与想去清单

    func toggleLike(_ postID: String) {
        if likedPostIDs.contains(postID) {
            likedPostIDs.remove(postID)
        } else {
            likedPostIDs.insert(postID)
        }
        persist()
    }

    @discardableResult
    func toggleWant(for post: DiscoverPost) -> Bool {
        if let index = wishlist.firstIndex(where: { $0.postID == post.id }) {
            wishlist.remove(at: index)
            persist()
            return false
        }
        wishlist.insert(WishlistItem(from: post), at: 0)
        persist()
        return true
    }

    func addWishlistItem(_ item: WishlistItem) {
        wishlist.insert(item, at: 0)
        persist()
    }

    func toggleVisited(_ itemID: String) {
        guard let index = wishlist.firstIndex(where: { $0.id == itemID }) else { return }
        wishlist[index].isVisited.toggle()
        persist()
    }

    func removeWishlistItem(_ itemID: String) {
        wishlist.removeAll { $0.id == itemID }
        persist()
    }

    // MARK: - 持久化

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snapshot = try? JSONDecoder().decode(DiscoverSnapshot.self, from: data) else {
            return
        }
        myPosts = snapshot.myPosts.sorted { $0.createdAt > $1.createdAt }
        likedPostIDs = Set(snapshot.likedPostIDs)
        wishlist = snapshot.wishlist.sorted { $0.createdAt > $1.createdAt }
    }

    private func persist() {
        let snapshot = DiscoverSnapshot(version: 1,
                                        myPosts: myPosts,
                                        likedPostIDs: Array(likedPostIDs),
                                        wishlist: wishlist)
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
