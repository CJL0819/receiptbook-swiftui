// SPDX-License-Identifier: MIT
// Copyright (c) 2026
import SwiftUI
import UIKit

/// 精美种草分享卡片导出页：无需后端即可把满意消费生成海报图发给微信 / 小红书。
struct DiscoverShareCardSheet: View {
    let post: DiscoverPost

    @EnvironmentObject private var receiptStore: ReceiptStore
    @Environment(\.dismiss) private var dismiss

    @State private var darkTheme = false
    @State private var hideExactAmount: Bool
    @State private var loadedPhoto: UIImage?
    @State private var shareImage: UIImage?
    @State private var showShareSheet = false

    init(post: DiscoverPost) {
        self.post = post
        _hideExactAmount = State(initialValue: post.hidesExactAmount)
    }

    private var previewPost: DiscoverPost {
        var copy = post
        copy.hidesExactAmount = hideExactAmount
        return copy
    }

    private var linkedReceipt: Receipt? {
        guard let receiptID = post.linkedReceiptID else { return nil }
        return receiptStore.receipts.first { $0.id == receiptID }
    }

    private var resolvedPhoto: UIImage? {
        if let loadedPhoto { return loadedPhoto }
        guard let receipt = linkedReceipt, receipt.pageCount > 0 else { return nil }
        return receiptStore.cachedPreviewImage(for: receipt, page: 0, maxPixel: 1000)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    DiscoverSharePoster(post: previewPost, photo: resolvedPhoto, dark: darkTheme)
                        .frame(width: 340)
                        .shadow(color: .black.opacity(0.14), radius: 20, y: 10)
                        .padding(.top, 12)

                    VStack(spacing: 12) {
                        Picker("卡片风格", selection: $darkTheme) {
                            Text("浅色画报").tag(false)
                            Text("深色画报").tag(true)
                        }
                        .pickerStyle(.segmented)

                        Toggle("隐私脱敏（仅显示消费区间）", isOn: $hideExactAmount)
                            .font(.subheadline)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(DiscoverStyle.cardBackground,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .padding(.horizontal, 20)

                    Button {
                        exportPoster()
                    } label: {
                        Label("保存或分享卡片图片", systemImage: "square.and.arrow.up")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.accentColor,
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
            .background(DiscoverStyle.pageBackground.ignoresSafeArea())
            .navigationTitle("分享种草卡")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let shareImage {
                    ShareSheet(items: [shareImage])
                }
            }
            .task(id: post.linkedReceiptID) {
                guard let receipt = linkedReceipt, receipt.pageCount > 0 else { return }
                loadedPhoto = await receiptStore.loadPreviewImage(for: receipt, page: 0, maxPixel: 1000)
            }
        }
    }

    @MainActor
    private func exportPoster() {
        let poster = DiscoverSharePoster(post: previewPost, photo: resolvedPhoto, dark: darkTheme)
            .frame(width: 360)
            .padding(20)
            .background(darkTheme ? Color(red: 0.08, green: 0.08, blue: 0.10) : Color(red: 0.94, green: 0.94, blue: 0.96))
            .environment(\.colorScheme, darkTheme ? .dark : .light)

        let renderer = ImageRenderer(content: poster)
        renderer.scale = 3.0
        if let image = renderer.uiImage {
            Haptics.done()
            shareImage = image
            showShareSheet = true
        }
    }
}

/// 供界面预览与 ImageRenderer 同步导出共用的海报视图。
struct DiscoverSharePoster: View {
    let post: DiscoverPost
    let photo: UIImage?
    var dark: Bool = false

    private var surface: Color {
        dark ? Color(red: 0.13, green: 0.13, blue: 0.16) : .white
    }

    private var primaryInk: Color {
        dark ? .white : Color(red: 0.10, green: 0.10, blue: 0.12)
    }

    private var secondaryInk: Color {
        dark ? Color.white.opacity(0.68) : Color(red: 0.42, green: 0.42, blue: 0.46)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                } else {
                    DiscoverCoverArtwork(post: post)
                }
            }
            .frame(height: 190)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    DiscoverVerdictPill(verdict: post.verdict, compact: false)
                    if post.isVerifiedSpend {
                        DiscoverVerifiedBadge(onDarkBackground: false)
                    }
                    Spacer()
                }

                Text(post.title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(primaryInk)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    Label(post.locationDisplayText, systemImage: "mappin.and.ellipse")
                    if let price = post.priceDisplayText {
                        Text("·")
                        Text(price)
                            .fontWeight(.semibold)
                            .foregroundStyle(primaryInk)
                    }
                }
                .font(.system(size: 12.5))
                .foregroundStyle(secondaryInk)

                Text("“\(post.summary)”")
                    .font(.system(size: 14))
                    .foregroundStyle(primaryInk.opacity(0.88))
                    .lineSpacing(4.5)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)

                if !post.highlights.isEmpty {
                    FlowLayout(spacing: 6) {
                        ForEach(post.highlights.prefix(6), id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(secondaryInk)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(primaryInk.opacity(0.06), in: Capsule())
                        }
                    }
                    .padding(.top, 2)
                }
            }

            Rectangle()
                .fill(primaryInk.opacity(0.08))
                .frame(height: 0.7)

            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                    Text("小票收纳 · 真实消费推荐")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(secondaryInk)
                }
                Spacer()
                Text(DiscoverDate.relativeString(for: post.createdAt))
                    .font(.system(size: 11))
                    .foregroundStyle(secondaryInk.opacity(0.8))
            }
        }
        .padding(18)
        .background(surface)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(primaryInk.opacity(dark ? 0.12 : 0.06), lineWidth: 0.8)
        }
    }
}
