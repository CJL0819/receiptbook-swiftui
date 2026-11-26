// SPDX-License-Identifier: MIT
// Copyright (c) 2026
import SwiftUI
import UIKit

// MARK: - 视觉常量与日期格式

enum DiscoverStyle {
    static let radius: CGFloat = 20
    static let gutter: CGFloat = 16
    static var pageBackground: Color { Color(uiColor: .systemGroupedBackground) }
    static var cardBackground: Color { Color(uiColor: .secondarySystemGroupedBackground) }
}

enum DiscoverDate {
    private static let monthDayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日"
        return f
    }()

    private static let fullFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月d日"
        return f
    }()

    static func relativeString(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "今天" }
        if calendar.isDateInYesterday(date) { return "昨天" }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: Date())).day ?? 0
        if days > 1 && days <= 7 { return "\(days) 天前" }
        if calendar.isDate(date, equalTo: Date(), toGranularity: .year) {
            return monthDayFormatter.string(from: date)
        }
        return fullFormatter.string(from: date)
    }
}

// MARK: - 顶部分段控件

/// 胶囊分段切换：广场 / 我的安利 / 想去（固定在 ScrollView 外，防止手势抢点击）。
struct DiscoverSegmentSwitch: View {
    @Binding var segment: DiscoverSegment
    let wishlistCount: Int
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 2) {
            ForEach(DiscoverSegment.allCases) { item in
                let selected = item == segment
                Button {
                    Haptics.selection()
                    withAnimation(.snappy(duration: 0.24)) { segment = item }
                } label: {
                    HStack(spacing: 4) {
                        Text(item.rawValue)
                            .font(.system(size: 13.5, weight: .semibold))
                        if item == .wishlist && wishlistCount > 0 {
                            Text("\(wishlistCount)")
                                .font(.system(size: 10.5, weight: .bold))
                                .monospacedDigit()
                                .foregroundStyle(selected ? Color.accentColor : Color.secondary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(
                                    Capsule().fill(selected ? Color.accentColor.opacity(0.14) : Color(.quaternarySystemFill))
                                )
                        }
                    }
                    .foregroundStyle(selected ? Color(.label) : Color.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background {
                        if selected {
                            Capsule(style: .continuous)
                                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                                .shadow(color: .black.opacity(0.08), radius: 4, y: 1)
                                .matchedGeometryEffect(id: "discover.segment", in: namespace)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("discover.segment.\(item.rawValue)")
            }
        }
        .padding(3)
        .background(Capsule(style: .continuous).fill(Color(.tertiarySystemFill)))
    }
}

// MARK: - 品类与城市筛选条

struct DiscoverCategoryBar: View {
    @Binding var selectedCategory: DiscoverCategory?
    @Binding var selectedCity: String?
    let cities: [String]

    var body: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(title: "全部",
                         symbol: "sparkles",
                         tint: Color(uiColor: .label),
                         isSelected: selectedCategory == nil,
                         identifier: "discover.category.all") {
                        selectedCategory = nil
                    }

                    ForEach(DiscoverCategory.allCases) { category in
                        chip(title: category.displayName,
                             symbol: category.symbolName,
                             tint: category.tintColor,
                             isSelected: selectedCategory == category,
                             identifier: "discover.category.\(category.displayName)") {
                            selectedCategory = selectedCategory == category ? nil : category
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 2)
            }
            .frame(height: 34)
            .mask(
                LinearGradient(stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: 0.02),
                    .init(color: .black, location: 0.96),
                    .init(color: .clear, location: 1),
                ], startPoint: .leading, endPoint: .trailing)
            )

            if !cities.isEmpty {
                cityMenu
                    .padding(.leading, 8)
                    .padding(.trailing, 16)
                    .frame(height: 34)
            }
        }
        .padding(.vertical, 6)
        .background(DiscoverStyle.pageBackground)
    }

    private func chip(title: String,
                      symbol: String,
                      tint: Color,
                      isSelected: Bool,
                      identifier: String,
                      action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            withAnimation(.snappy(duration: 0.22)) { action() }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(isSelected ? Color.white : Color.primary.opacity(0.74))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background {
                Capsule(style: .continuous)
                    .fill(isSelected ? AnyShapeStyle(tint) : AnyShapeStyle(DiscoverStyle.cardBackground))
                    .shadow(color: .black.opacity(isSelected ? 0.10 : 0.04),
                            radius: isSelected ? 5 : 3, y: 1)
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(isSelected ? Color.white.opacity(0.16) : Color.primary.opacity(0.06),
                                  lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private var cityMenu: some View {
        let isFiltered = selectedCity != nil
        return Menu {
            Button {
                Haptics.selection()
                withAnimation(.snappy(duration: 0.22)) { selectedCity = nil }
            } label: {
                Label("全部城市", systemImage: selectedCity == nil ? "checkmark" : "globe.asia.australia")
            }

            Divider()

            ForEach(cities, id: \.self) { city in
                Button {
                    Haptics.selection()
                    withAnimation(.snappy(duration: 0.22)) {
                        selectedCity = selectedCity == city ? nil : city
                    }
                } label: {
                    if selectedCity == city {
                        Label(city, systemImage: "checkmark")
                    } else {
                        Text(city)
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 10.5, weight: .semibold))
                Text(selectedCity ?? "城市")
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(isFiltered ? Color.white : Color.primary.opacity(0.74))
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background {
                Capsule(style: .continuous)
                    .fill(isFiltered ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(DiscoverStyle.cardBackground))
                    .shadow(color: .black.opacity(isFiltered ? 0.10 : 0.04), radius: 3, y: 1)
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(isFiltered ? Color.white.opacity(0.16) : Color.primary.opacity(0.06), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("discover.cityFilter")
    }
}

// MARK: - 徽章与标签

struct DiscoverVerdictPill: View {
    let verdict: SpendVerdict
    var compact: Bool = true

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: verdict.symbolName)
                .font(.system(size: 9.5, weight: .bold))
            Text(compact ? verdict.shortLabel : verdict.displayName)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(verdict.tintColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
        .background(verdict.tintColor.opacity(0.13), in: Capsule())
    }
}

struct DiscoverVerifiedBadge: View {
    var onDarkBackground: Bool = false

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 9.5, weight: .semibold))
            Text("实付认证")
                .font(.system(size: 10.5, weight: .semibold))
        }
        .foregroundStyle(onDarkBackground ? Color.white : Color(uiColor: .systemTeal))
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(
            Capsule().fill(onDarkBackground ? Color.white.opacity(0.20) : Color(uiColor: .systemTeal).opacity(0.13))
        )
    }
}

// MARK: - 封面图（关联真实票据异步图 / 编辑风主题画报）

struct DiscoverPostCover: View {
    let post: DiscoverPost
    var height: CGFloat = 168

    @EnvironmentObject private var receiptStore: ReceiptStore
    @State private var loaded: (id: String, image: UIImage)?

    private var linkedReceipt: Receipt? {
        guard let receiptID = post.linkedReceiptID else { return nil }
        return receiptStore.receipts.first { $0.id == receiptID }
    }

    private var resolvedPhoto: UIImage? {
        guard let receipt = linkedReceipt, receipt.pageCount > 0 else { return nil }
        if let cached = receiptStore.cachedPreviewImage(for: receipt, page: 0, maxPixel: 1000) {
            return cached
        }
        return loaded?.id == receipt.id ? loaded?.image : nil
    }

    var body: some View {
        ZStack {
            if let photo = resolvedPhoto {
                photoCover(photo)
            } else {
                DiscoverCoverArtwork(post: post)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.6)
        }
        .task(id: "\(post.linkedReceiptID ?? "none")-\(receiptStore.version)") {
            guard let receipt = linkedReceipt, receipt.pageCount > 0 else {
                loaded = nil
                return
            }
            if let cached = receiptStore.cachedPreviewImage(for: receipt, page: 0, maxPixel: 1000) {
                loaded = (id: receipt.id, image: cached)
                return
            }
            let image = await receiptStore.loadPreviewImage(for: receipt, page: 0, maxPixel: 1000)
            guard !Task.isCancelled else { return }
            loaded = image.map { (id: receipt.id, image: $0) }
        }
    }

    private func photoCover(_ photo: UIImage) -> some View {
        ZStack(alignment: .bottomLeading) {
            Image(uiImage: photo)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()

            LinearGradient(colors: [.clear, .black.opacity(0.18), .black.opacity(0.64)],
                           startPoint: .top,
                           endPoint: .bottom)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: post.category.symbolName)
                            .font(.system(size: 10, weight: .semibold))
                        Text(post.category.displayName)
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.38), in: Capsule())

                    Spacer()

                    if post.isVerifiedSpend {
                        DiscoverVerifiedBadge(onDarkBackground: true)
                    }
                }

                Spacer()

                HStack(alignment: .bottom) {
                    Label(post.locationDisplayText, systemImage: "mappin.and.ellipse")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.92))
                        .lineLimit(1)

                    Spacer()

                    if let price = post.priceDisplayText {
                        Text(price)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.45), in: Capsule())
                    }
                }
            }
            .padding(12)
        }
    }
}

/// 精致的编辑风主题封面（供无实拍图或广场演示推荐卡片使用）。
struct DiscoverCoverArtwork: View {
    let post: DiscoverPost

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: post.coverTheme.colors,
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)

            // 柔光装饰球
            Circle()
                .fill(post.coverTheme.accentGlow.opacity(0.34))
                .frame(width: 170, height: 170)
                .blur(radius: 46)
                .offset(x: 180, y: -50)

            // 右下角大号低饱和水印图标
            Image(systemName: post.category.symbolName)
                .font(.system(size: 74, weight: .regular))
                .foregroundStyle(.white.opacity(0.11))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, 18)
                .padding(.bottom, 12)

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    HStack(spacing: 4) {
                        Image(systemName: post.category.symbolName)
                            .font(.system(size: 10, weight: .semibold))
                        Text(post.category.displayName)
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.16), in: Capsule())

                    if post.isVerifiedSpend {
                        DiscoverVerifiedBadge(onDarkBackground: true)
                    }

                    Spacer()
                }

                Spacer(minLength: 10)

                Text(post.locationDisplayText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.76))
                    .lineLimit(1)

                HStack(alignment: .firstTextBaseline) {
                    Text(post.title)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Spacer(minLength: 8)

                    if let price = post.priceDisplayText {
                        Text(price)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(.white.opacity(0.18), in: Capsule())
                    }
                }
                .padding(.top, 3)
            }
            .padding(14)
        }
    }
}

// MARK: - 推荐流卡片

struct DiscoverPostCard: View {
    let post: DiscoverPost
    let isLiked: Bool
    let likeCount: Int
    let isWanted: Bool
    let wantCount: Int
    var onOpen: () -> Void
    var onLike: () -> Void
    var onWant: () -> Void
    var onShare: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                Haptics.selection()
                onOpen()
            } label: {
                VStack(alignment: .leading, spacing: 12) {
                    headerRow

                    DiscoverPostCover(post: post, height: 156)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(post.title)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Text(post.summary)
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                            .lineSpacing(3.5)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                    }

                    if !post.highlights.isEmpty {
                        FlowLayout(spacing: 6) {
                            ForEach(post.highlights.prefix(4), id: \.self) { tag in
                                Text("#\(tag)")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(Color(.tertiarySystemFill), in: Capsule())
                            }
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("discover.card.\(post.id)")

            Divider().opacity(0.45)

            footerRow
        }
        .padding(14)
        .background(DiscoverStyle.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: DiscoverStyle.radius, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 10, y: 3)
    }

    private var headerRow: some View {
        HStack(spacing: 9) {
            Circle()
                .fill(LinearGradient(colors: post.coverTheme.colors,
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
                .frame(width: 30, height: 30)
                .overlay {
                    Text(String(post.authorName.prefix(1)))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                }

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(post.authorName)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.primary)
                    if post.isMine {
                        Text("我的推荐")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color.accentColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(Color.accentColor.opacity(0.12), in: Capsule())
                    } else if let badge = post.authorBadge, !badge.isEmpty {
                        Text(badge)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.tertiary)
                    }
                }

                Text("\(post.locationDisplayText) · \(DiscoverDate.relativeString(for: post.createdAt))")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 6)

            DiscoverVerdictPill(verdict: post.verdict, compact: true)
        }
    }

    private var footerRow: some View {
        HStack(spacing: 14) {
            if let price = post.priceDisplayText {
                Text(price)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            }

            Spacer(minLength: 4)

            Button {
                Haptics.selection()
                onLike()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .font(.system(size: 13.5, weight: .semibold))
                    if likeCount > 0 {
                        Text("\(likeCount)")
                            .font(.system(size: 12.5, weight: .medium))
                            .monospacedDigit()
                    }
                }
                .foregroundStyle(isLiked ? Color(uiColor: .systemPink) : .secondary)
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isLiked ? "取消赞" : "有用")

            Button {
                Haptics.selection()
                onWant()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: isWanted ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 13.5, weight: .semibold))
                    Text(isWanted ? "已想去" : "想去")
                        .font(.system(size: 12.5, weight: .semibold))
                    if wantCount > 0 {
                        Text("\(wantCount)")
                            .font(.system(size: 11.5, weight: .medium))
                            .monospacedDigit()
                            .opacity(0.75)
                    }
                }
                .foregroundStyle(isWanted ? Color.white : Color.accentColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(isWanted ? Color.accentColor : Color.accentColor.opacity(0.12))
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("discover.want.\(post.id)")

            Button {
                Haptics.selection()
                onShare()
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(4)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("生成分享卡")
        }
    }
}
