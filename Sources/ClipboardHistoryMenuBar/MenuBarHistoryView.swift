import SwiftUI

struct MenuBarHistoryView: View {
    @ObservedObject var store: ClipboardHistoryStore
    let shortcutDescription: String
    let arrowX: CGFloat
    let onOpenSettings: () -> Void

    @State private var copiedItemID: UUID?
    @State private var copiedBadgeTask: Task<Void, Never>?
    @State private var isShowingFavorites = false

    private let cornerRadius: CGFloat = 20
    private let arrowWidth: CGFloat = 24
    private let arrowHeight: CGFloat = 12
    private let panelPadding: CGFloat = 16

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                panelCard
                    .padding(.top, arrowHeight)

                PopoverArrowShape()
                    .fill(panelBackground)
                    .frame(width: arrowWidth, height: arrowHeight)
                    .overlay(alignment: .bottom) {
                        PopoverArrowShape()
                            .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                    }
                    .offset(x: resolvedArrowX(in: proxy.size.width) - (arrowWidth / 2), y: 1)
            }
            .padding(.top, 1)
            .padding(.horizontal, 1)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func resolvedArrowX(in availableWidth: CGFloat) -> CGFloat {
        let minX = cornerRadius + (arrowWidth / 2)
        let maxX = max(minX, availableWidth - cornerRadius - (arrowWidth / 2))
        return min(max(arrowX, minX), maxX)
    }

    private var visibleItems: [ClipboardHistoryItem] {
        isShowingFavorites ? store.favoriteItems : store.history
    }

    private var panelCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            if visibleItems.isEmpty {
                emptyState
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 12) {
                        ForEach(visibleItems) { item in
                            HistoryRow(
                                item: item,
                                store: store,
                                isCopied: copiedItemID == item.id
                            ) {
                                handleCopy(item)
                            } onDelete: {
                                handleDelete(item)
                            } onFavoriteToggle: {
                                store.setFavorite(id: item.id, isFavorite: !item.isFavorite)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            footer
        }
        .padding(panelPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(panelBackground)
                .shadow(color: .black.opacity(0.12), radius: 16, y: 8)
        )
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    private var panelBackground: some ShapeStyle {
        Color(nsColor: .windowBackgroundColor)
    }

    private var header: some View {
        HStack {
            Text(isShowingFavorites ? "剪贴板收藏" : "剪贴板历史")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Text(shortcutDescription)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.04)))

            Spacer()

            Button(action: { store.clearHistory() }) {
                Image(systemName: "trash")
                    .font(.system(size: 11))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(!store.history.contains(where: { !$0.isFavorite }))
            .help("清空未收藏历史")
        }
    }

    private var footer: some View {
        ZStack {
            HStack {
                Button(action: { onOpenSettings() }) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.primary.opacity(0.05)))
                }
                .buttonStyle(.plain)
                .help("设置")

                Spacer()

                Button(action: { NSApplication.shared.terminate(nil) }) {
                    Image(systemName: "power")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.red.opacity(0.7))
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.red.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .help("退出应用")
            }

            Button(action: { isShowingFavorites.toggle() }) {
                Image(systemName: isShowingFavorites ? "list.bullet" : "star.fill")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(isShowingFavorites ? Color.secondary : Color.yellow)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Color.primary.opacity(0.05)))
            }
            .buttonStyle(.plain)
            .help(isShowingFavorites ? "查看普通列表" : "查看收藏列表")
        }
        .padding(.top, 4)
    }

    private func handleCopy(_ item: ClipboardHistoryItem) {
        guard store.copy(item) else { return }

        copiedBadgeTask?.cancel()
        copiedItemID = item.id

        copiedBadgeTask = Task {
            try? await Task.sleep(for: .seconds(1.2))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                copiedItemID = nil
            }
        }
    }

    private func handleDelete(_ item: ClipboardHistoryItem) {
        copiedBadgeTask?.cancel()
        if copiedItemID == item.id {
            copiedItemID = nil
        }
        withAnimation(.easeInOut(duration: 0.18)) {
            store.remove(item)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 30))
                .foregroundStyle(.secondary)

            Text("等待新的复制内容")
                .font(.system(size: 16, weight: .medium))

            Text(isShowingFavorites ? "点击条目星标后，收藏会显示在这里。" : "复制任意文本或图片后，这里会自动出现历史记录。")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct PopoverArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

private struct HistoryRow: View {
    let item: ClipboardHistoryItem
    let store: ClipboardHistoryStore
    let isCopied: Bool
    let onCopy: () -> Void
    let onDelete: () -> Void
    let onFavoriteToggle: () -> Void

    @State private var isHovered = false
    @State private var isFavoriteHovered = false
    @State private var isDeleteHovered = false
    @State private var isRemoving = false
    @State private var crumbleProgress: CGFloat = 0

    var body: some View {
        rowContent
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isHovered ? Color.primary.opacity(0.06) : Color.primary.opacity(0.03))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.primary.opacity(isHovered ? 0.12 : 0.06), lineWidth: 0.5)
        )
        .opacity(isRemoving ? max(0.18, 1 - crumbleProgress * 1.25) : 1)
        .scaleEffect(isRemoving ? 1 - (crumbleProgress * 0.035) : 1, anchor: .trailing)
        .offset(x: isRemoving ? crumbleProgress * 8 : 0)
        .overlay(crumbleOverlay)
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
                if !hovering {
                    isFavoriteHovered = false
                    isDeleteHovered = false
                }
            }
        }
        .onTapGesture {
            guard !isRemoving else { return }
            onCopy()
        }
        .onAppear {
            store.loadPreviewIfNeeded(for: item)
        }
        .onChange(of: item.imageFileName) { _ in
            store.loadPreviewIfNeeded(for: item)
        }
        .animation(.easeInOut(duration: 0.16), value: isHovered)
        .animation(.easeOut(duration: 0.22), value: crumbleProgress)
    }

    private var rowContent: some View {
        HStack(alignment: .center, spacing: 12) {
            if item.kind == .image {
                imagePreview
            }

            // 内容详情
            Text(item.displayDetail)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(3)
                .frame(maxWidth: .infinity, maxHeight: 44, alignment: .leading)

            // 状态与动作
            ZStack(alignment: .trailing) {
                VStack(alignment: .trailing, spacing: 4) {
                    Text(item.updatedAt.formatted(.relative(presentation: .named)))
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                        .opacity(isCopied ? 0 : 1)

                    if !isCopied {
                        HStack(spacing: 7) {
                            favoriteButton
                            deleteButton
                        }
                        .frame(width: 43, height: 18, alignment: .trailing)
                    }
                }

                if isCopied {
                    Text("已复制")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.blue))
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .frame(width: 68, height: 44, alignment: .trailing)
        }
    }

    private var imagePreview: some View {
        ZStack {
            Color.primary.opacity(0.04)

            if let image = store.previewImage(for: item) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: 72, height: 44)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
        )
    }

    private var favoriteButton: some View {
        Button(action: onFavoriteToggle) {
            Image(systemName: item.isFavorite ? "star.fill" : "star")
                .font(.system(size: 13))
                .foregroundStyle(favoriteIconColor)
                .frame(width: 18, height: 18)
        }
        .buttonStyle(RowIconButtonStyle(
            isHovered: isFavoriteHovered,
            isVisible: true,
            hoverColor: .yellow,
            pressedOpacity: 0.18,
            hoveredOpacity: 0.1
        ))
        .disabled(isRemoving)
        .help(item.isFavorite ? "取消收藏" : "收藏")
        .onHover { hovering in
            withAnimation(.spring(response: 0.18, dampingFraction: 0.72)) {
                isFavoriteHovered = hovering
            }
        }
    }

    private var deleteButton: some View {
        Button(action: beginDelete) {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 13))
                .foregroundStyle(deleteIconColor)
                .frame(width: 18, height: 18)
        }
        .buttonStyle(RowIconButtonStyle(
            isHovered: isDeleteHovered,
            isVisible: isHovered,
            hoverColor: .red,
            pressedOpacity: 0.16,
            hoveredOpacity: 0.08
        ))
        .opacity(isHovered ? 1 : 0)
        .disabled(!isHovered || isRemoving)
        .allowsHitTesting(isHovered && !isRemoving)
        .accessibilityHidden(!isHovered)
        .help("删除")
        .onHover { hovering in
            withAnimation(.spring(response: 0.18, dampingFraction: 0.72)) {
                isDeleteHovered = hovering
            }
        }
    }

    private var favoriteIconColor: Color {
        if item.isFavorite {
            return isFavoriteHovered ? .yellow.opacity(0.95) : .yellow
        }
        return isFavoriteHovered ? .yellow.opacity(0.72) : .secondary.opacity(0.55)
    }

    private var deleteIconColor: Color {
        if isDeleteHovered {
            return .red.opacity(0.72)
        }
        return .secondary.opacity(0.42)
    }

    private var crumbleOverlay: some View {
        ZStack(alignment: .trailing) {
            ForEach(0..<8, id: \.self) { index in
                CrumbleShard(index: index, progress: crumbleProgress)
                    .opacity(isRemoving ? 1 : 0)
            }
        }
        .padding(.trailing, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
        .allowsHitTesting(false)
    }

    private func beginDelete() {
        guard !isRemoving else { return }

        isRemoving = true
        crumbleProgress = 0

        withAnimation(.easeOut(duration: 0.22)) {
            crumbleProgress = 1
        }

        Task {
            try? await Task.sleep(for: .milliseconds(220))
            await MainActor.run {
                onDelete()
            }
        }
    }
}

private struct RowIconButtonStyle: ButtonStyle {
    let isHovered: Bool
    let isVisible: Bool
    let hoverColor: Color
    let pressedOpacity: Double
    let hoveredOpacity: Double

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Circle())
            .scaleEffect(scale(isPressed: configuration.isPressed))
            .background(
                Circle()
                    .fill(backgroundColor(isPressed: configuration.isPressed))
            )
            .animation(.spring(response: 0.18, dampingFraction: 0.68), value: configuration.isPressed)
            .animation(.spring(response: 0.2, dampingFraction: 0.72), value: isHovered)
            .animation(.easeInOut(duration: 0.14), value: isVisible)
    }

    private func scale(isPressed: Bool) -> CGFloat {
        if isPressed {
            return 0.86
        }
        if isHovered {
            return 1.14
        }
        return isVisible ? 1 : 0.92
    }

    private func backgroundColor(isPressed: Bool) -> Color {
        if isPressed {
            return hoverColor.opacity(pressedOpacity)
        }
        if isHovered {
            return hoverColor.opacity(hoveredOpacity)
        }
        return .clear
    }
}

private struct CrumbleShard: View {
    let index: Int
    let progress: CGFloat

    private var startOffset: CGSize {
        let x = CGFloat((index % 4) * 8)
        let y = CGFloat((index / 4) * 9) - 7
        return CGSize(width: -x, height: y)
    }

    private var endOffset: CGSize {
        let direction = index.isMultiple(of: 2) ? CGFloat(1) : CGFloat(-1)
        let x = CGFloat(18 + index * 3)
        let y = direction * CGFloat(8 + (index % 3) * 7)
        return CGSize(width: x, height: y)
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
            .fill(fillColor)
            .frame(width: width, height: height)
            .rotationEffect(.degrees(Double(progress) * Double(rotation)))
            .offset(
                x: startOffset.width + (endOffset.width * progress),
                y: startOffset.height + (endOffset.height * progress)
            )
            .opacity(1 - progress)
            .scaleEffect(1 - progress * 0.25)
    }

    private var fillColor: Color {
        switch index % 3 {
        case 0:
            return .red.opacity(0.24)
        case 1:
            return .secondary.opacity(0.22)
        default:
            return .primary.opacity(0.16)
        }
    }

    private var width: CGFloat {
        CGFloat(5 + (index % 3) * 2)
    }

    private var height: CGFloat {
        CGFloat(3 + (index % 2) * 2)
    }

    private var rotation: CGFloat {
        let sign = index.isMultiple(of: 2) ? CGFloat(1) : CGFloat(-1)
        return sign * CGFloat(28 + index * 6)
    }
}
