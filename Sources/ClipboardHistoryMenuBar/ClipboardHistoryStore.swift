import AppKit
import Combine
import CryptoKit
import Foundation
import ImageIO

@MainActor
final class ClipboardHistoryStore: ObservableObject {
    @Published private(set) var history: [ClipboardHistoryItem] = []

    private let autoDeleteSettingsStore: AutoDeleteSettingsStore
    private let historyCapacitySettingsStore: HistoryCapacitySettingsStore
    private let pasteboard = NSPasteboard.general
    private let storageKey = "clipboard.history.items"
    private let imageDirectoryName = "ClipboardHistoryMenuBarImages"
    private let imagePreviewPixelLimit = 88
    private let imagePreviewCache: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 120
        cache.totalCostLimit = 16 * 1024 * 1024
        return cache
    }()
    private var monitorTimer: Timer?
    private var lastKnownChangeCount: Int
    private var ignoredFingerprint: String?
    private var cancellables = Set<AnyCancellable>()
    private var cachedPreviewFileNames = Set<String>()
    private var loadingPreviewFileNames = Set<String>()
    @Published private var imagePreviewCacheGeneration = 0

    private lazy var imageStorageDirectoryURL: URL = {
        let applicationSupportURL = try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let fallbackURL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support", isDirectory: true)
        let baseURL = applicationSupportURL ?? fallbackURL
        let directoryURL = baseURL.appendingPathComponent(imageDirectoryName, isDirectory: true)

        try? FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        return directoryURL
    }()

    init(
        autoDeleteSettingsStore: AutoDeleteSettingsStore,
        historyCapacitySettingsStore: HistoryCapacitySettingsStore
    ) {
        self.autoDeleteSettingsStore = autoDeleteSettingsStore
        self.historyCapacitySettingsStore = historyCapacitySettingsStore
        lastKnownChangeCount = pasteboard.changeCount
        loadHistory()
        removeUnusedImageFiles()
        let removedItems = enforceHistoryCapacity()
        if !removedItems.isEmpty {
            commitHistoryChanges(removedItems: removedItems)
        }
        bindHistoryCapacitySettings()
        runDueAutoDeleteIfNeeded(referenceDate: .now)
        startMonitoring()
    }

    func copy(_ item: ClipboardHistoryItem) -> Bool {
        copyToPasteboard(item)
    }

    var favoriteItems: [ClipboardHistoryItem] {
        history.filter(\.isFavorite)
    }

    func clearHistory() {
        let removedItems = history.filter { !$0.isFavorite }
        history.removeAll { !$0.isFavorite }
        commitHistoryChanges(removedItems: removedItems)
    }

    func remove(_ item: ClipboardHistoryItem) {
        guard let index = history.firstIndex(where: { $0.id == item.id }) else { return }
        let removedItem = history.remove(at: index)
        commitHistoryChanges(removedItems: [removedItem])
    }

    @discardableResult
    func removeItem(id: UUID) -> Bool {
        guard let item = history.first(where: { $0.id == id }) else { return false }
        remove(item)
        return true
    }

    func previewImage(for item: ClipboardHistoryItem) -> NSImage? {
        guard item.kind == .image, let imageFileName = item.imageFileName else { return nil }
        return imagePreviewCache.object(forKey: imageFileName as NSString)
    }

    func loadPreviewIfNeeded(for item: ClipboardHistoryItem) {
        guard item.kind == .image, let imageFileName = item.imageFileName else { return }
        guard imagePreviewCache.object(forKey: imageFileName as NSString) == nil else { return }
        guard !loadingPreviewFileNames.contains(imageFileName) else { return }

        loadingPreviewFileNames.insert(imageFileName)
        let imageURL = imageStorageDirectoryURL.appendingPathComponent(imageFileName)
        let pixelLimit = imagePreviewPixelLimit

        Task {
            let loadTask = Task.detached(priority: .utility) {
                Self.makePreviewImage(at: imageURL, pixelLimit: pixelLimit)
            }
            let result = await loadTask.value
            finishPreviewLoad(result, fileName: imageFileName)
        }
    }

    func imageData(for item: ClipboardHistoryItem) -> Data? {
        guard item.kind == .image, let imageFileName = item.imageFileName else { return nil }
        return imageData(fileName: imageFileName)
    }

    func imageData(fileName: String) -> Data? {
        let imageURL = imageStorageDirectoryURL.appendingPathComponent(fileName)
        return try? Data(contentsOf: imageURL)
    }

    func webHistoryItems() -> [ClipboardHistoryItem] {
        guard let limit = historyCapacitySettingsStore.effectiveLimit else {
            return history
        }

        var remainingNonFavoriteCount = limit
        return history.filter { item in
            if item.isFavorite {
                return true
            }

            guard remainingNonFavoriteCount > 0 else { return false }
            remainingNonFavoriteCount -= 1
            return true
        }
    }

    @discardableResult
    func setFavorite(id: UUID, isFavorite: Bool) -> Bool {
        guard let index = history.firstIndex(where: { $0.id == id }) else { return false }
        guard history[index].isFavorite != isFavorite else { return true }

        var updatedHistory = history
        updatedHistory[index].isFavorite = isFavorite
        history = updatedHistory
        let removedItems = enforceHistoryCapacity()
        commitHistoryChanges(removedItems: removedItems)
        return true
    }

    @discardableResult
    func insertRemoteText(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let item = ClipboardHistoryItem(
            kind: .text,
            source: .remoteWeb,
            textContent: trimmed,
            fingerprint: fingerprint(for: Data(trimmed.utf8))
        )
        upsertHistoryItem(item)
        return true
    }

    @discardableResult
    func insertRemoteImage(_ data: Data) -> Bool {
        guard let image = NSImage(data: data) else { return false }
        guard let pngData = image.pngData else { return false }
        guard let item = makeImageItem(from: image, pngData: pngData, source: .remoteWeb) else {
            return false
        }

        upsertHistoryItem(item)
        return true
    }

    private func startMonitoring() {
        let timer = Timer(timeInterval: 0.6, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.runDueAutoDeleteIfNeeded(referenceDate: .now)
                self.capturePasteboardIfNeeded()
            }
        }

        monitorTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func capturePasteboardIfNeeded() {
        guard pasteboard.changeCount != lastKnownChangeCount else { return }
        lastKnownChangeCount = pasteboard.changeCount

        guard let item = makeHistoryItemFromPasteboard() else { return }

        if item.fingerprint == ignoredFingerprint {
            ignoredFingerprint = nil
            return
        }

        upsertHistoryItem(item)
    }

    private func copyToPasteboard(_ item: ClipboardHistoryItem) -> Bool {
        switch item.kind {
        case .text:
            let trimmed = item.trimmedTextContent
            guard !trimmed.isEmpty else { return false }

            ignoredFingerprint = item.fingerprint
            pasteboard.clearContents()
            pasteboard.setString(trimmed, forType: .string)
            lastKnownChangeCount = pasteboard.changeCount
            return true
        case .image:
            guard let image = fullResolutionImage(for: item) else { return false }

            ignoredFingerprint = item.fingerprint
            pasteboard.clearContents()
            let didWrite = pasteboard.writeObjects([image])
            if didWrite {
                lastKnownChangeCount = pasteboard.changeCount
            }
            return didWrite
        }
    }

    private func makeHistoryItemFromPasteboard() -> ClipboardHistoryItem? {
        if let imageItem = makeImageItemFromPasteboard() {
            return imageItem
        }

        guard let content = pasteboard.string(forType: .string) else { return nil }
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        return ClipboardHistoryItem(
            kind: .text,
            source: .localClipboard,
            textContent: trimmed,
            fingerprint: fingerprint(for: Data(trimmed.utf8))
        )
    }

    private func makeImageItemFromPasteboard() -> ClipboardHistoryItem? {
        guard let image = NSImage(pasteboard: pasteboard) else { return nil }
        guard let pngData = image.pngData else { return nil }

        return makeImageItem(from: image, pngData: pngData, source: .localClipboard)
    }

    private func makeImageItem(
        from image: NSImage,
        pngData: Data,
        source: ClipboardHistorySource
    ) -> ClipboardHistoryItem? {

        let fingerprint = fingerprint(for: pngData)
        let fileName = "\(fingerprint).png"
        let fileURL = imageStorageDirectoryURL.appendingPathComponent(fileName)

        do {
            if !FileManager.default.fileExists(atPath: fileURL.path) {
                try pngData.write(to: fileURL, options: [.atomic])
            }
        } catch {
            return nil
        }

        return ClipboardHistoryItem(
            kind: .image,
            source: source,
            imageFileName: fileName,
            imageWidth: image.size.width,
            imageHeight: image.size.height,
            imageFileSizeBytes: pngData.count,
            fingerprint: fingerprint
        )
    }

    private func upsertHistoryItem(_ item: ClipboardHistoryItem) {
        if let existingIndex = history.firstIndex(where: { $0.fingerprint == item.fingerprint }) {
            var existingItem = history.remove(at: existingIndex)
            let wasFavorite = existingItem.isFavorite
            existingItem.updatedAt = .now
            existingItem.source = item.source
            existingItem.textContent = item.textContent
            existingItem.imageFileName = item.imageFileName ?? existingItem.imageFileName
            existingItem.imageWidth = item.imageWidth ?? existingItem.imageWidth
            existingItem.imageHeight = item.imageHeight ?? existingItem.imageHeight
            existingItem.imageFileSizeBytes = item.imageFileSizeBytes ?? existingItem.imageFileSizeBytes
            existingItem.isFavorite = wasFavorite
            history.insert(existingItem, at: 0)
        } else {
            history.insert(item, at: 0)
        }

        let removedItems = enforceHistoryCapacity()

        commitHistoryChanges(removedItems: removedItems)
    }

    @discardableResult
    private func enforceHistoryCapacity() -> [ClipboardHistoryItem] {
        guard let limit = historyCapacitySettingsStore.effectiveLimit else { return [] }

        let nonFavoriteCount = history.filter { !$0.isFavorite }.count
        guard nonFavoriteCount > limit else { return [] }

        let overflowCount = nonFavoriteCount - limit
        return removeOldestNonFavoriteItems(count: overflowCount)
    }

    private func bindHistoryCapacitySettings() {
        historyCapacitySettingsStore.$settings
            .dropFirst()
            .sink { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    let removedItems = self.enforceHistoryCapacity()
                    self.commitHistoryChanges(removedItems: removedItems)
                }
            }
            .store(in: &cancellables)
    }

    private func commitHistoryChanges(removedItems: [ClipboardHistoryItem] = []) {
        let referencedImageFileNames = Set(history.compactMap(\.imageFileName))
        let removedImageFileNames = Set(removedItems.compactMap(\.imageFileName))
        for fileName in removedImageFileNames where !referencedImageFileNames.contains(fileName) {
            deleteImageFile(named: fileName)
        }
        persistHistory()
    }

    private func persistHistory() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(history) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func loadHistory() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        guard let items = try? JSONDecoder().decode([ClipboardHistoryItem].self, from: data) else { return }
        var loadedItems = items
        let didBackfillFileSizes = backfillImageFileSizes(in: &loadedItems)

        history = loadedItems
        if didBackfillFileSizes {
            persistHistory()
        }
    }

    private func backfillImageFileSizes(in items: inout [ClipboardHistoryItem]) -> Bool {
        var didBackfill = false

        for index in items.indices {
            guard items[index].kind == .image,
                  items[index].imageFileSizeBytes == nil,
                  let imageFileName = items[index].imageFileName,
                  let fileSizeBytes = imageFileSizeBytes(fileName: imageFileName) else {
                continue
            }

            items[index].imageFileSizeBytes = fileSizeBytes
            didBackfill = true
        }

        return didBackfill
    }

    private func imageFileSizeBytes(fileName: String) -> Int? {
        let imageURL = imageStorageDirectoryURL.appendingPathComponent(fileName)
        return try? imageURL.resourceValues(forKeys: [.fileSizeKey]).fileSize
    }

    private func removeUnusedImageFiles() {
        let referencedFiles = Set(history.compactMap(\.imageFileName))
        let fileURLs = (try? FileManager.default.contentsOfDirectory(
            at: imageStorageDirectoryURL,
            includingPropertiesForKeys: nil
        )) ?? []

        for fileURL in fileURLs where !referencedFiles.contains(fileURL.lastPathComponent) {
            try? FileManager.default.removeItem(at: fileURL)
            invalidatePreviewCache(for: fileURL.lastPathComponent)
        }
        invalidateUnreferencedPreviewCache(referencedFiles: referencedFiles)
    }

    private func deleteImageFile(named fileName: String) {
        try? FileManager.default.removeItem(
            at: imageStorageDirectoryURL.appendingPathComponent(fileName)
        )
        invalidatePreviewCache(for: fileName)
    }

    private func fullResolutionImage(for item: ClipboardHistoryItem) -> NSImage? {
        guard item.kind == .image, let imageFileName = item.imageFileName else { return nil }
        let imageURL = imageStorageDirectoryURL.appendingPathComponent(imageFileName)
        return NSImage(contentsOf: imageURL)
    }

    private func finishPreviewLoad(_ result: ImagePreviewLoadResult?, fileName: String) {
        loadingPreviewFileNames.remove(fileName)

        guard let result, history.contains(where: { $0.imageFileName == fileName }) else {
            return
        }

        imagePreviewCache.setObject(result.image, forKey: fileName as NSString, cost: result.cost)
        cachedPreviewFileNames.insert(fileName)
        imagePreviewCacheGeneration += 1
    }

    private func invalidatePreviewCache(for fileName: String) {
        imagePreviewCache.removeObject(forKey: fileName as NSString)
        loadingPreviewFileNames.remove(fileName)
        guard cachedPreviewFileNames.remove(fileName) != nil else { return }
        imagePreviewCacheGeneration += 1
    }

    private func invalidateUnreferencedPreviewCache(referencedFiles: Set<String>) {
        let unreferencedCachedFileNames = cachedPreviewFileNames.subtracting(referencedFiles)
        for fileName in unreferencedCachedFileNames {
            imagePreviewCache.removeObject(forKey: fileName as NSString)
        }
        cachedPreviewFileNames = cachedPreviewFileNames.intersection(referencedFiles)
        loadingPreviewFileNames = loadingPreviewFileNames.intersection(referencedFiles)
        if !unreferencedCachedFileNames.isEmpty {
            imagePreviewCacheGeneration += 1
        }
    }

    private nonisolated static func makePreviewImage(
        at imageURL: URL,
        pixelLimit: Int
    ) -> ImagePreviewLoadResult? {
        guard let imageSource = CGImageSourceCreateWithURL(imageURL as CFURL, nil) else {
            return nil
        }

        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: pixelLimit
        ] as CFDictionary

        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options) else {
            return nil
        }

        let image = NSImage(cgImage: cgImage, size: CGSize(width: cgImage.width, height: cgImage.height))
        let cost = max(1, cgImage.bytesPerRow * cgImage.height)
        return ImagePreviewLoadResult(image: image, cost: cost)
    }

    private func runDueAutoDeleteIfNeeded(referenceDate: Date) {
        guard autoDeleteSettingsStore.settings.isEnabled else { return }

        let lastExecutionDate = autoDeleteSettingsStore.lastExecutionDate ?? referenceDate
        guard referenceDate.timeIntervalSince(lastExecutionDate) >= autoDeleteSettingsStore.effectiveInterval else {
            return
        }

        performAutoDelete()
        autoDeleteSettingsStore.markExecution(date: referenceDate)
    }

    private func performAutoDelete() {
        switch autoDeleteSettingsStore.settings.deletionAction {
        case .deleteAll:
            clearHistory()
        case .deleteOldestTen:
            removeOldestItems(count: 10)
        case .deleteOldestCustom:
            removeOldestItems(count: autoDeleteSettingsStore.settings.customDeleteCount)
        }
    }

    private func removeOldestItems(count: Int) {
        let actualCount = min(max(0, count), history.filter { !$0.isFavorite }.count)
        guard actualCount > 0 else { return }

        let removedItems = removeOldestNonFavoriteItems(count: actualCount)
        commitHistoryChanges(removedItems: removedItems)
    }

    private func removeOldestNonFavoriteItems(count: Int) -> [ClipboardHistoryItem] {
        var removedItems: [ClipboardHistoryItem] = []
        var remainingCount = max(0, count)
        var index = history.count - 1

        while remainingCount > 0, index >= 0 {
            if history[index].isFavorite {
                index -= 1
                continue
            }

            removedItems.append(history.remove(at: index))
            remainingCount -= 1
            index -= 1
        }

        return removedItems
    }

    private func fingerprint(for data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

private extension NSImage {
    var pngData: Data? {
        guard let tiffRepresentation else { return nil }
        guard let bitmapRepresentation = NSBitmapImageRep(data: tiffRepresentation) else { return nil }
        return bitmapRepresentation.representation(using: .png, properties: [:])
    }
}

private struct ImagePreviewLoadResult {
    let image: NSImage
    let cost: Int
}
