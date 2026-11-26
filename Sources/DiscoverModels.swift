// SPDX-License-Identifier: MIT
// Copyright (c) 2026
import SwiftUI

// MARK: - 路由与分栏

/// 发现页内部路由（统一走同一条 NavigationStack）。
enum DiscoverRoute: Hashable {
    case detail(DiscoverPost)
    case receipt(Receipt)
}

/// 发现页顶部分段：广场推荐 / 我的安利 / 想去清单。
enum DiscoverSegment: String, CaseIterable, Identifiable {
    case feed = "广场"
    case mine = "我的安利"
    case wishlist = "想去"
    var id: String { rawValue }
}

// MARK: - 分类与评价

/// 种草内容品类。
enum DiscoverCategory: String, Codable, CaseIterable, Identifiable {
    case food       // 美食
    case cafe       // 咖啡甜品
    case culture    // 演出展览
    case travel     // 旅行玩乐
    case lifestyle  // 好物体验
    case stay       // 出行住宿

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .food: return "美食"
        case .cafe: return "咖啡甜品"
        case .culture: return "演出展览"
        case .travel: return "旅行玩乐"
        case .lifestyle: return "好物体验"
        case .stay: return "出行住宿"
        }
    }

    var symbolName: String {
        switch self {
        case .food: return "fork.knife"
        case .cafe: return "cup.and.saucer.fill"
        case .culture: return "theatermasks.fill"
        case .travel: return "map.fill"
        case .lifestyle: return "sparkles"
        case .stay: return "bed.double.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .food: return Color(uiColor: .systemOrange)
        case .cafe: return Color(uiColor: .systemBrown)
        case .culture: return Color(uiColor: .systemPink)
        case .travel: return Color(uiColor: .systemTeal)
        case .lifestyle: return Color(uiColor: .systemIndigo)
        case .stay: return Color(uiColor: .systemBlue)
        }
    }

    /// 根据记账票据类型做默认推荐品类推断。
    static func inferred(from type: ReceiptType) -> DiscoverCategory {
        switch type {
        case .receipt: return .food
        case .invoice: return .food
        case .ticket: return .culture
        case .train, .flight, .toll: return .travel
        case .other: return .lifestyle
        }
    }
}

/// 消费体验口碑等级。
enum SpendVerdict: String, Codable, CaseIterable, Identifiable {
    case mustGo       // 必去 / 强烈推荐
    case recommended  // 值得去
    case avoid        // 避雷

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .mustGo: return "强烈推荐"
        case .recommended: return "值得去"
        case .avoid: return "避雷提醒"
        }
    }

    var shortLabel: String {
        switch self {
        case .mustGo: return "必去"
        case .recommended: return "推荐"
        case .avoid: return "避雷"
        }
    }

    var symbolName: String {
        switch self {
        case .mustGo: return "flame.fill"
        case .recommended: return "hand.thumbsup.fill"
        case .avoid: return "exclamationmark.triangle.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .mustGo: return Color(uiColor: .systemOrange)
        case .recommended: return Color(uiColor: .systemGreen)
        case .avoid: return Color(uiColor: .systemRed)
        }
    }
}

/// 无实拍图或精选广场卡片使用的编辑风格渐变主题。
enum CoverTheme: String, Codable, CaseIterable, Identifiable {
    case warmAmber
    case crimsonNight
    case coastalBlue
    case kyotoMatcha
    case twilightPlum
    case espresso

    var id: String { rawValue }

    var title: String {
        switch self {
        case .warmAmber: return "暖阳琥珀"
        case .crimsonNight: return "烟火绯红"
        case .coastalBlue: return "海岸靛蓝"
        case .kyotoMatcha: return "山林青黛"
        case .twilightPlum: return "剧场暮紫"
        case .espresso: return "烘焙深咖"
        }
    }

    var colors: [Color] {
        switch self {
        case .warmAmber:
            return [Color(red: 0.78, green: 0.43, blue: 0.19), Color(red: 0.45, green: 0.21, blue: 0.14)]
        case .crimsonNight:
            return [Color(red: 0.68, green: 0.20, blue: 0.24), Color(red: 0.26, green: 0.10, blue: 0.15)]
        case .coastalBlue:
            return [Color(red: 0.15, green: 0.36, blue: 0.56), Color(red: 0.08, green: 0.17, blue: 0.30)]
        case .kyotoMatcha:
            return [Color(red: 0.17, green: 0.42, blue: 0.34), Color(red: 0.09, green: 0.21, blue: 0.19)]
        case .twilightPlum:
            return [Color(red: 0.38, green: 0.24, blue: 0.54), Color(red: 0.15, green: 0.11, blue: 0.26)]
        case .espresso:
            return [Color(red: 0.34, green: 0.24, blue: 0.19), Color(red: 0.15, green: 0.11, blue: 0.10)]
        }
    }

    var accentGlow: Color {
        switch self {
        case .warmAmber: return Color(red: 1.0, green: 0.78, blue: 0.42)
        case .crimsonNight: return Color(red: 1.0, green: 0.48, blue: 0.45)
        case .coastalBlue: return Color(red: 0.45, green: 0.80, blue: 1.0)
        case .kyotoMatcha: return Color(red: 0.55, green: 0.90, blue: 0.70)
        case .twilightPlum: return Color(red: 0.78, green: 0.60, blue: 1.0)
        case .espresso: return Color(red: 0.86, green: 0.67, blue: 0.48)
        }
    }

    static func defaultTheme(for category: DiscoverCategory) -> CoverTheme {
        switch category {
        case .food: return .crimsonNight
        case .cafe: return .espresso
        case .culture: return .twilightPlum
        case .travel: return .coastalBlue
        case .lifestyle: return .warmAmber
        case .stay: return .kyotoMatcha
        }
    }
}

// MARK: - 推荐内容模型

/// 一条消费推荐 / 好店安利。
/// 既支持从本地真实记账票据一键生成（带实付认证与票据照片），也支持作为广场推荐流数据结构。
struct DiscoverPost: Codable, Identifiable, Equatable, Hashable {
    var id: String
    var title: String
    var summary: String
    var highlights: [String]
    var category: DiscoverCategory
    var verdict: SpendVerdict
    var city: String
    var address: String?
    var amount: Double?
    var perCapita: Double?
    /// 隐私脱敏：为 true 时不暴露精确消费金额，仅展示价格区间（如 ¥100–200）。
    var hidesExactAmount: Bool
    /// 关联的本地记账票据 ID（有值时展示真实票据照片并支持跳转查看原账单）。
    var linkedReceiptID: String?
    /// 社区示例或真实关联票据是否有真实消费凭证背书。
    var isVerifiedSpend: Bool
    var authorName: String
    var authorBadge: String?
    var isMine: Bool
    var createdAt: Date
    var likeCount: Int
    var wantCount: Int
    var coverTheme: CoverTheme

    init(id: String = UUID().uuidString,
         title: String,
         summary: String,
         highlights: [String] = [],
         category: DiscoverCategory,
         verdict: SpendVerdict = .mustGo,
         city: String,
         address: String? = nil,
         amount: Double? = nil,
         perCapita: Double? = nil,
         hidesExactAmount: Bool = false,
         linkedReceiptID: String? = nil,
         isVerifiedSpend: Bool = true,
         authorName: String = "我",
         authorBadge: String? = nil,
         isMine: Bool = true,
         createdAt: Date = Date(),
         likeCount: Int = 0,
         wantCount: Int = 0,
         coverTheme: CoverTheme? = nil) {
        self.id = id
        self.title = title
        self.summary = summary
        self.highlights = highlights
        self.category = category
        self.verdict = verdict
        self.city = city
        self.address = address
        self.amount = amount
        self.perCapita = perCapita
        self.hidesExactAmount = hidesExactAmount
        self.linkedReceiptID = linkedReceiptID
        self.isVerifiedSpend = isVerifiedSpend
        self.authorName = authorName
        self.authorBadge = authorBadge
        self.isMine = isMine
        self.createdAt = createdAt
        self.likeCount = likeCount
        self.wantCount = wantCount
        self.coverTheme = coverTheme ?? CoverTheme.defaultTheme(for: category)
    }

    /// 展示用的消费文案（自动遵循隐私脱敏规则）。
    var priceDisplayText: String? {
        if let perCapita, perCapita > 0 {
            if hidesExactAmount {
                return "人均 \(Self.priceRange(for: perCapita))"
            }
            return "人均 ¥\(Int(perCapita.rounded()))"
        }
        if let amount, amount > 0 {
            if hidesExactAmount {
                return "消费 \(Self.priceRange(for: amount))"
            }
            return "实付 \(amount.yuan)"
        }
        return nil
    }

    /// 隐私脱敏价格区间。
    static func priceRange(for value: Double) -> String {
        switch value {
        case ..<50: return "¥50 内"
        case 50..<100: return "¥50–100"
        case 100..<200: return "¥100–200"
        case 200..<500: return "¥200–500"
        case 500..<1000: return "¥500–1000"
        default: return "¥1000+"
        }
    }

    var locationDisplayText: String {
        let trimmedCity = city.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedCity.isEmpty { return trimmedCity }
        if let address, !address.isEmpty { return address }
        return "未知地点"
    }
}

// MARK: - 想去清单模型

/// 「想去」清单条目：可由广场种草一键收藏，也可手动记录，后续可直接衔接旅行导图。
struct WishlistItem: Codable, Identifiable, Equatable, Hashable {
    var id: String
    var postID: String?
    var title: String
    var city: String
    var address: String?
    var category: DiscoverCategory
    var estimatedSpend: String
    var note: String
    var isVisited: Bool
    var createdAt: Date

    init(id: String = UUID().uuidString,
         postID: String? = nil,
         title: String,
         city: String,
         address: String? = nil,
         category: DiscoverCategory = .food,
         estimatedSpend: String = "",
         note: String = "",
         isVisited: Bool = false,
         createdAt: Date = Date()) {
        self.id = id
        self.postID = postID
        self.title = title
        self.city = city
        self.address = address
        self.category = category
        self.estimatedSpend = estimatedSpend
        self.note = note
        self.isVisited = isVisited
        self.createdAt = createdAt
    }

    init(from post: DiscoverPost) {
        self.init(postID: post.id,
                  title: post.title,
                  city: post.city,
                  address: post.address,
                  category: post.category,
                  estimatedSpend: post.priceDisplayText ?? "",
                  note: post.summary)
    }
}

// MARK: - 广场数据源协议（无后端纯本地实现，预留未来平滑接后端扩展点）

protocol DiscoverFeedProvider {
    func loadCommunityPosts() async -> [DiscoverPost]
}

/// 本地演示广场数据提供方：无需任何后端服务即可完整体验「发现 / 种草 / 想去」链路。
struct LocalSampleFeedProvider: DiscoverFeedProvider {
    func loadCommunityPosts() async -> [DiscoverPost] {
        Self.samplePosts
    }

    static let samplePosts: [DiscoverPost] = {
        let calendar = Calendar.current
        let now = Date()
        func daysAgo(_ days: Int) -> Date {
            calendar.date(byAdding: .day, value: -days, to: now) ?? now
        }

        return [
            DiscoverPost(
                id: "sample-post-1",
                title: "老吉士酒家（天平路老店）",
                summary: "外婆红烧肉和油爆虾闭眼点，甜口但一点都不腻。饭点排队夸张，建议提前一周电话订位或下午 4:50 直接去拿第一轮号。",
                highlights: ["外婆红烧肉", "油爆虾", "蟹粉豆腐", "提前订位"],
                category: .food,
                verdict: .mustGo,
                city: "上海",
                address: "徐汇区天平路 41 号",
                amount: 348,
                perCapita: 174,
                hidesExactAmount: false,
                isVerifiedSpend: true,
                authorName: "林屿",
                authorBadge: "本帮菜常客",
                isMine: false,
                createdAt: daysAgo(1),
                likeCount: 64,
                wantCount: 41,
                coverTheme: .crimsonNight
            ),
            DiscoverPost(
                id: "sample-post-2",
                title: "阿那亚孤独图书馆 · 海边剧场",
                summary: "傍晚海风很大但落日蓝调太治愈了！看完《海边的卡夫卡》顺着沙滩走回去，门票和场刊都值回票价，记得一定带防风外套。",
                highlights: ["海边剧场", "落日蓝调", "带防风外套", "周末逃离"],
                category: .culture,
                verdict: .mustGo,
                city: "秦皇岛",
                address: "昌黎县黄金海岸阿那亚社区",
                amount: 320,
                perCapita: 320,
                hidesExactAmount: false,
                isVerifiedSpend: true,
                authorName: "陈末",
                authorBadge: "戏剧控",
                isMine: false,
                createdAt: daysAgo(2),
                likeCount: 92,
                wantCount: 73,
                coverTheme: .coastalBlue
            ),
            DiscoverPost(
                id: "sample-post-3",
                title: "Metal Hands 铁手咖啡（五道营）",
                summary: "荷花 Dirty 入口绵密，带一点桂花尾韵。胡同里的小院子阳光洒进来很舒服，工作日十点半之前去基本不用等位。",
                highlights: ["荷花 Dirty", "胡同小院", "工作日不排队"],
                category: .cafe,
                verdict: .recommended,
                city: "北京",
                address: "东城区五道营胡同 61 号",
                amount: 86,
                perCapita: 43,
                hidesExactAmount: false,
                isVerifiedSpend: true,
                authorName: "苏打",
                authorBadge: "咖啡地图",
                isMine: false,
                createdAt: daysAgo(4),
                likeCount: 47,
                wantCount: 36,
                coverTheme: .espresso
            ),
            DiscoverPost(
                id: "sample-post-4",
                title: "JR 嵯峨野观光小火车 · 岚山线",
                summary: "五号富贵号露天车厢一定要提前抢！穿过保津川峡谷的时候满眼绿意，下车顺路逛天龙寺和渡月桥，半天行程节奏刚刚好。",
                highlights: ["5 号露天车厢", "保津川峡谷", "岚山半日游"],
                category: .travel,
                verdict: .mustGo,
                city: "京都",
                address: "京都市右京区嵯峨天龙寺车之道町",
                amount: 240,
                perCapita: 120,
                hidesExactAmount: true,
                isVerifiedSpend: true,
                authorName: "远山",
                authorBadge: "铁道旅行",
                isMine: false,
                createdAt: daysAgo(6),
                likeCount: 118,
                wantCount: 95,
                coverTheme: .kyotoMatcha
            ),
            DiscoverPost(
                id: "sample-post-5",
                title: "明婷饭店 · 荷叶酱肉与脑花豆腐",
                summary: "老成都苍蝇馆子天花板升级版，脑花豆腐香辣入味拌饭一绝，荷叶酱肉肥瘦刚好。三个人点五个菜才花了两百出头，性价比拉满。",
                highlights: ["脑花豆腐", "荷叶酱肉", "超高性价比"],
                category: .food,
                verdict: .mustGo,
                city: "成都",
                address: "金牛区外曹家巷 26 号",
                amount: 218,
                perCapita: 73,
                hidesExactAmount: false,
                isVerifiedSpend: true,
                authorName: "阿泽",
                authorBadge: "川味雷达",
                isMine: false,
                createdAt: daysAgo(9),
                likeCount: 83,
                wantCount: 62,
                coverTheme: .warmAmber
            ),
            DiscoverPost(
                id: "sample-post-6",
                title: "中国美术学院象山校区 · 毕业季展览",
                summary: "王澍设计的建筑本身就像一件巨型艺术品，水岸山居和民艺博物馆特别出片。展馆跨度大，穿一双舒服的鞋能慢慢逛完一下午。",
                highlights: ["建筑美学", "民艺博物馆", "30 元通票"],
                category: .culture,
                verdict: .recommended,
                city: "杭州",
                address: "西湖区转塘街道象山路 352 号",
                amount: 30,
                perCapita: 30,
                hidesExactAmount: false,
                isVerifiedSpend: true,
                authorName: "知白",
                authorBadge: "看展爱好者",
                isMine: false,
                createdAt: daysAgo(12),
                likeCount: 55,
                wantCount: 44,
                coverTheme: .twilightPlum
            ),
            DiscoverPost(
                id: "sample-post-7",
                title: "某网红观景露台酒吧（慎点套餐）",
                summary: "夜景确实能看到江景，但最低消费和 15% 服务费菜单上字极小，两杯调酒偏甜冰块多，性价比一般。想看江景更推荐去旁边的公共滨江步道。",
                highlights: ["低消提醒", "服务费 15%", "性价比偏低"],
                category: .lifestyle,
                verdict: .avoid,
                city: "上海",
                address: "黄浦区外滩沿线",
                amount: 428,
                perCapita: 214,
                hidesExactAmount: true,
                isVerifiedSpend: true,
                authorName: "小满",
                authorBadge: "真实避坑",
                isMine: false,
                createdAt: daysAgo(15),
                likeCount: 131,
                wantCount: 8,
                coverTheme: .espresso
            ),
            DiscoverPost(
                id: "sample-post-8",
                title: "拙政园 · 早七点半雨天入园",
                summary: "避开旅游团的唯一秘诀就是卡开门第一批进！细雨落在荷塘和飞檐上安静极了，逛完顺路去平江路吃一碗哑巴生煎，完美的一天。",
                highlights: ["早场避人群", "雨天园林", "顺路平江路"],
                category: .travel,
                verdict: .mustGo,
                city: "苏州",
                address: "姑苏区东北街 178 号",
                amount: 80,
                perCapita: 80,
                hidesExactAmount: false,
                isVerifiedSpend: true,
                authorName: "闻溪",
                authorBadge: "江南慢游",
                isMine: false,
                createdAt: daysAgo(19),
                likeCount: 76,
                wantCount: 59,
                coverTheme: .kyotoMatcha
            ),
        ]
    }()
}
