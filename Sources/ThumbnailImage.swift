// SPDX-License-Identifier: MIT
// Copyright (c) 2026
import SwiftUI
import UIKit

/// 列表 / 网格里的缩略图。
///
/// 关键点：**body 里绝不读盘解码**。缓存命中就同步显示，
/// 未命中则先占位、后台用 ImageIO 降采样，避免滚动时主线程被解码卡住。
struct ThumbnailImage: View {
    let receipt: Receipt
    var page: Int = 0
    var maxPixel: CGFloat = 512
    var placeholderSymbol: String = "doc.text.image"
    var placeholderFontSize: CGFloat = 15
    var placeholderWeight: Font.Weight = .regular
    var placeholderBackground: Color = Color(.tertiarySystemFill)
    var placeholderForeground: Color = .secondary

    @EnvironmentObject private var store: ReceiptStore
    @State private var loaded: (id: String, image: UIImage)?

    private var resolvedImage: UIImage? {
        if let cached = store.cachedThumbnail(for: receipt, page: page) {
            return cached
        }
        return loaded?.id == receipt.id ? loaded?.image : nil
    }

    var body: some View {
        ZStack {
            if let resolved = resolvedImage {
                Image(uiImage: resolved)
                    .resizable()
                    .scaledToFill()
            } else {
                placeholderBackground
                Image(systemName: placeholderSymbol)
                    .font(.system(size: placeholderFontSize, weight: placeholderWeight))
                    .foregroundStyle(placeholderForeground)
            }
        }
        .task(id: "\(receipt.id)-\(page)-\(store.version)") {
            if let cached = store.cachedThumbnail(for: receipt, page: page) {
                loaded = (id: receipt.id, image: cached)
                return
            }
            let image = await store.loadThumbnail(for: receipt, page: page, maxPixel: maxPixel)
            guard !Task.isCancelled else { return }
            loaded = image.map { (id: receipt.id, image: $0) }
        }
    }
}
