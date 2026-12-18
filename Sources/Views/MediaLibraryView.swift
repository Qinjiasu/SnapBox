import SwiftUI
import UIKit
import AVKit
import Photos

/// The offline media library tab: saved files, live download progress, the compliant
/// link saver and the Pro-gated built-in browser.
struct MediaLibraryView: View {
    @EnvironmentObject private var library: OfflineLibraryStore
    @EnvironmentObject private var downloads: DownloadManager
    @EnvironmentObject private var storeManager: StoreManager

    @State private var filter: LibraryFilter = .all
    @State private var showLinkSheet = false
    @State private var browserTarget: BrowserTarget?
    @State private var showPaywall = false
    @State private var previewItem: OfflineMedia?
    @State private var pendingDelete: OfflineMedia?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    summaryCard
                    if !downloads.jobs.isEmpty {
                        downloadSection
                    }
                    filterBar
                    content
                }
                .padding(.bottom, 28)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle(L10n.t("Offline Library"))
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    ThemeToggleButton(size: 30)
                    Button {
                        openBrowser()
                    } label: {
                        Image(systemName: "safari")
                    }
                    .accessibilityLabel(L10n.t("Built-in browser"))
                    Button {
                        showLinkSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .fontWeight(.semibold)
                    }
                    .accessibilityLabel(L10n.t("Save from a link"))
                }
            }
            .sheet(isPresented: $showLinkSheet) {
                LinkSaveSheet()
                    .appAppearance()
            }
            .fullScreenCover(item: $browserTarget) { target in
                MediaBrowserView(initialURL: target.url)
                    .appAppearance()
            }
            .sheet(item: $previewItem) { item in
                MediaPlayerView(item: item)
                    .appAppearance()
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
                    .appAppearance()
            }
            .alert(L10n.t("Delete this file?"), isPresented: deleteBinding, presenting: pendingDelete) { item in
                Button(L10n.t("Delete"), role: .destructive) {
                    library.delete(item)
                    Haptics.tap()
                }
                Button(L10n.t("Cancel"), role: .cancel) { }
            } message: { item in
                Text(L10n.f("「%@」will be removed from the offline library.", item.title))
            }
            .alert(L10n.t("Download failed"), isPresented: errorBinding) {
                Button(L10n.t("OK"), role: .cancel) { downloads.errorMessage = nil }
            } message: {
                Text(downloads.errorMessage ?? "")
            }
        }
    }

    // MARK: - Summary

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(colors: [Color(hex: "#4F8EF7"), Color(hex: "#2257C6")],
                                           startPoint: .topLeading,
                                           endPoint: .bottomTrailing)
                        )
                        .frame(width: 44, height: 44)
                    Image(systemName: "tray.and.arrow.down.fill")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("Offline files"))
                        .font(.system(size: 16, weight: .bold))
                    Text(L10n.f("%lld files · %@", library.items.count, formatBytes(library.totalBytes)))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            if storeManager.isPro {
                HStack(spacing: 6) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.orange)
                    Text(L10n.t("Pro unlocked · unlimited offline library & media sniffing"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.f("Free plan: %lld / %lld files", library.items.count, SnapBoxLimits.freeOfflineLimit))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)

                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.08))
                            Capsule()
                                .fill(Color.orange)
                                .frame(width: proxy.size.width * quotaProgress)
                        }
                    }
                    .frame(height: 5)

                    Button {
                        showPaywall = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 11))
                            Text(L10n.f("%@ to unlock lifetime Pro", storeManager.displayPrice))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule(style: .continuous).fill(Color.orange.opacity(0.14)))
                        .foregroundStyle(.orange)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var quotaProgress: CGFloat {
        let limit = CGFloat(SnapBoxLimits.freeOfflineLimit)
        guard limit > 0 else { return 0 }
        return min(CGFloat(library.items.count) / limit, 1)
    }

    // MARK: - Active downloads

    private var downloadSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("Downloading"))
                .font(.system(size: 13, weight: .bold))

            ForEach(downloads.jobs) { job in
                downloadRow(job)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
        .padding(.horizontal, 16)
    }

    private func downloadRow(_ job: DownloadJob) -> some View {
        HStack(spacing: 10) {
            Image(systemName: job.isHLS ? "dot.radiowaves.left.and.right" : job.kind.symbolName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.orange)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(job.title)
                        .font(.system(size: 12.5, weight: .medium))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text("\(Int((min(max(job.progress, 0), 1) * 100).rounded()))%")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                ProgressView(value: min(max(job.progress, 0), 1))
                    .progressViewStyle(.linear)
                    .tint(.orange)

                Text(L10n.f("%@ · %@", job.isHLS ? "HLS" : job.kind.title, formatBytes(job.receivedBytes)))
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }

            Button {
                Haptics.tap()
                downloads.cancel(id: job.id)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("Cancel"))
        }
        .padding(.vertical, 2)
    }

    // MARK: - Filters & list

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(.all, title: L10n.t("All"), count: library.items.count)
                filterChip(.video, title: L10n.t("Video"), count: library.filtered(.video).count)
                filterChip(.audio, title: L10n.t("Audio"), count: library.filtered(.audio).count)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
        }
    }

    private func filterChip(_ value: LibraryFilter, title: String, count: Int) -> some View {
        let isSelected = filter == value
        return Button {
            filter = value
            Haptics.select()
        } label: {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text("\(count)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(isSelected ? Color.white.opacity(0.65) : Color.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background(
                Capsule(style: .continuous)
                    .fill(isSelected ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.primary.opacity(isSelected ? 0 : 0.07), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var content: some View {
        let items = filteredItems
        if items.isEmpty {
            emptyState
        } else {
            VStack(spacing: 10) {
                ForEach(items) { item in
                    mediaRow(item)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var filteredItems: [OfflineMedia] {
        switch filter {
        case .all: return library.items
        case .video: return library.filtered(.video)
        case .audio: return library.filtered(.audio)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 38, weight: .light))
                .foregroundStyle(.tertiary)
            Text(filter == .all ? L10n.t("No offline files yet") : L10n.t("Nothing in this category"))
                .font(.system(size: 14, weight: .semibold))
            Text(L10n.t("Tap + to paste an authorized MP4 / M4A / HLS link, or open the built-in browser to find public media on a page."))
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 26)
    }

    private func mediaRow(_ item: OfflineMedia) -> some View {
        Button {
            previewItem = item
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(colors: [badgeColor(item.kind), badgeColor(item.kind).opacity(0.65)],
                                           startPoint: .topLeading,
                                           endPoint: .bottomTrailing)
                        )
                        .frame(width: 46, height: 46)
                    Image(systemName: item.kind.symbolName)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 6) {
                        Text(item.formatLabel)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.orange.opacity(0.12)))
                        Text("\(formatBytes(item.fileSize)) · \(item.createdAt.formatted(date: .abbreviated, time: .shortened))")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                Image(systemName: "play.circle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(.orange.opacity(0.85))
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(UIColor.secondarySystemGroupedBackground))
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                previewItem = item
            } label: {
                Label(L10n.t("Play"), systemImage: "play.fill")
            }
            Button(role: .destructive) {
                pendingDelete = item
            } label: {
                Label(L10n.t("Delete"), systemImage: "trash")
            }
        }
    }

    private func badgeColor(_ kind: MediaKind) -> Color {
        switch kind {
        case .video: return Color(hex: "#F08A24")
        case .audio: return Color(hex: "#1FA971")
        }
    }

    // MARK: - Helpers

    private var deleteBinding: Binding<Bool> {
        Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { downloads.errorMessage != nil },
            set: { if !$0 { downloads.errorMessage = nil } }
        )
    }

    private func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }

    private func openBrowser() {
        if storeManager.isPro {
            browserTarget = BrowserTarget(url: nil)
        } else {
            showPaywall = true
        }
    }
}

enum LibraryFilter: String, CaseIterable, Identifiable {
    case all
    case video
    case audio

    var id: String { rawValue }
}

// MARK: - Link saver

/// Paste an authorized direct link (MP4 / M4A / HLS) or a web page address.
/// Media sniffing on a web page belongs to Pro; direct saving is free up to 3 files.
struct LinkSaveSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var library: OfflineLibraryStore
    @EnvironmentObject private var downloads: DownloadManager

    @State private var linkText = ""
    @State private var errorMessage: String?
    @State private var showPaywall = false
    @State private var browserTarget: BrowserTarget?
    @State private var notice: String?

    private var trimmed: String {
        linkText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var classified: MediaLinkKind {
        guard let url = MediaLink.normalize(linkText) else { return .invalid }
        return MediaLink.classify(url)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerCard
                    inputCard
                    if let errorMessage {
                        errorBanner(errorMessage)
                    }
                    actionButton
                    rulesCard
                }
                .padding(16)
                .padding(.bottom, 24)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle(L10n.t("Save from a Link"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("Close")) { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
                    .appAppearance()
            }
            .fullScreenCover(item: $browserTarget) { target in
                MediaBrowserView(initialURL: target.url)
                    .appAppearance()
            }
            .alert(L10n.t("Notice"), isPresented: noticeBinding) {
                Button(L10n.t("OK"), role: .cancel) {
                    notice = nil
                    dismiss()
                }
            } message: {
                Text(notice ?? "")
            }
        }
        .appAppearance()
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "link.badge.plus")
                .font(.system(size: 25, weight: .semibold))
                .foregroundStyle(.orange)
            Text(L10n.t("Authorized media link"))
                .font(.system(size: 19, weight: .bold))
            Text(L10n.t("Paste an authorized media link (MP4 / M4A / HLS) or a web page address."))
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField(L10n.t("Paste an authorized media link (MP4 / M4A / HLS) or a web page address"),
                      text: $linkText,
                      axis: .vertical)
                .lineLimit(2...4)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(size: 14))
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(UIColor.tertiarySystemFill))
                )
                .onChange(of: linkText) { _, _ in
                    errorMessage = nil
                }

            HStack(spacing: 10) {
                Button {
                    if let clipboard = UIPasteboard.general.string {
                        linkText = clipboard.trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                } label: {
                    Label(L10n.t("Paste from clipboard"), systemImage: "doc.on.clipboard")
                        .font(.system(size: 12.5, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.orange)

                Spacer()

                if !linkText.isEmpty {
                    Button {
                        linkText = ""
                        errorMessage = nil
                    } label: {
                        Label(L10n.t("Clear"), systemImage: "xmark.circle")
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
            }

            if !linkText.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: detectionSymbol)
                        .font(.system(size: 11, weight: .semibold))
                    Text(detectionText)
                        .font(.system(size: 11.5, weight: .medium))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(detectionColor)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    private func errorBanner(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12))
                .foregroundStyle(.red)
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(.red)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.red.opacity(0.08))
        )
    }

    private var actionButton: some View {
        Button {
            handlePrimary()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: primarySymbol)
                Text(primaryTitle)
                    .font(.system(size: 15, weight: .bold))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(trimmed.isEmpty ? Color.orange.opacity(0.4) : Color.orange)
            )
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .disabled(trimmed.isEmpty)
    }

    private var rulesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("Compliance rules"))
                .font(.system(size: 13, weight: .bold))

            rule(L10n.t("Only save public media you are authorized to keep."))
            rule(L10n.t("No DRM bypass: encrypted or DRM-protected streams are refused."))
            rule(L10n.t("Generic protocols only: MP4 / M4A direct links and HLS playlists. No site-specific scripts."))
            rule(L10n.t("Free plan keeps 3 offline files. Pro unlocks unlimited files and media sniffing in the built-in browser."))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    private func rule(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(Color.orange.opacity(0.5))
                .frame(width: 4, height: 4)
                .padding(.top, 6)
            Text(text)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Detection copy

    private var detectionText: String {
        switch classified {
        case .invalid:
            return L10n.t("Link format not recognised.")
        case .direct(.video):
            return L10n.t("MP4 video link · saves directly to the offline library.")
        case .direct(.audio):
            return L10n.t("M4A / audio link · saves directly to the offline library.")
        case .hls:
            return L10n.t("HLS playlist · segments are downloaded and joined on this iPhone.")
        case .webPage:
            return storeManager.isPro
                ? L10n.t("Web page · opens in the built-in browser and lists public media to save.")
                : L10n.t("Web page · media sniffing is a Pro feature.")
        }
    }

    private var detectionSymbol: String {
        switch classified {
        case .invalid: return "questionmark.circle.fill"
        case .direct, .hls: return "checkmark.circle.fill"
        case .webPage: return storeManager.isPro ? "safari.fill" : "crown.fill"
        }
    }

    private var detectionColor: Color {
        switch classified {
        case .invalid: return .red
        case .direct, .hls: return .green
        case .webPage: return storeManager.isPro ? .orange : .orange
        }
    }

    private var primaryTitle: String {
        switch classified {
        case .invalid, .direct, .hls:
            return L10n.t("Save offline")
        case .webPage:
            return storeManager.isPro
                ? L10n.t("Open in built-in browser")
                : L10n.t("Unlock Pro to sniff this page")
        }
    }

    private var primarySymbol: String {
        switch classified {
        case .webPage: return "safari"
        default: return "arrow.down.circle.fill"
        }
    }

    private var noticeBinding: Binding<Bool> {
        Binding(
            get: { notice != nil },
            set: { if !$0 { notice = nil } }
        )
    }

    // MARK: - Actions

    private func handlePrimary() {
        errorMessage = nil
        guard let url = MediaLink.normalize(linkText) else {
            errorMessage = L10n.t("This link cannot be opened. Paste an authorized http(s) media link.")
            return
        }

        switch MediaLink.classify(url) {
        case .invalid:
            errorMessage = L10n.t("This link cannot be opened. Paste an authorized http(s) media link.")
        case .direct(let kind):
            _ = startDownload(url: url, kind: kind, isHLS: false)
        case .hls:
            _ = startDownload(url: url, kind: .video, isHLS: true)
        case .webPage:
            if storeManager.isPro {
                browserTarget = BrowserTarget(url: url)
            } else {
                showPaywall = true
            }
        }
    }

    @discardableResult
    private func startDownload(url: URL, kind: MediaKind, isHLS: Bool) -> Bool {
        guard url.scheme?.lowercased() == "https" else {
            errorMessage = L10n.t("Please use an https link.")
            return false
        }
        let total = library.items.count + downloads.activeCount
        if !storeManager.isPro && total >= SnapBoxLimits.freeOfflineLimit {
            showPaywall = true
            return false
        }
        Haptics.tap()
        downloads.start(url: url, title: nil, kind: kind, isHLS: isHLS)
        notice = L10n.t("Added to downloads. Open the Offline Library tab to follow its progress.")
        return true
    }
}

// MARK: - Player & export

/// Plays a saved file from the local sandbox, with one-tap save to Photos (video),
/// system share / export and delete.
struct MediaPlayerView: View {
    let item: OfflineMedia

    @EnvironmentObject private var library: OfflineLibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var player: AVPlayer?
    @State private var showShare = false
    @State private var message: String?
    @State private var confirmDelete = false
    @State private var isSavingToPhotos = false

    private var fileURL: URL { library.url(for: item) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    playerArea
                    infoCard
                    actionButtons
                }
                .padding(16)
                .padding(.bottom, 20)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("Close")) { dismiss() }
                }
            }
            .sheet(isPresented: $showShare) {
                ShareSheet(url: fileURL)
                    .appAppearance()
            }
            .confirmationDialog(L10n.t("Delete this file?"), isPresented: $confirmDelete, titleVisibility: .visible) {
                Button(L10n.t("Delete"), role: .destructive) {
                    player?.pause()
                    library.delete(item)
                    Haptics.tap()
                    dismiss()
                }
                Button(L10n.t("Cancel"), role: .cancel) { }
            } message: {
                Text(L10n.t("The file will be removed from this iPhone."))
            }
            .alert(L10n.t("Notice"), isPresented: messageBinding) {
                Button(L10n.t("OK"), role: .cancel) { message = nil }
            } message: {
                Text(message ?? "")
            }
        }
        .appAppearance()
        .onAppear {
            let player = AVPlayer(url: fileURL)
            self.player = player
            player.play()
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }

    private var playerArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            if item.kind == .audio {
                HStack(spacing: 10) {
                    Image(systemName: "music.note")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color(hex: "#1FA971")))
                    Text(item.title)
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(2)
                }
            }

            VideoPlayer(player: player)
                .aspectRatio(item.kind == .video ? 16.0 / 9.0 : nil, contentMode: .fit)
                .frame(maxWidth: .infinity, minHeight: item.kind == .video ? 200 : 90, maxHeight: item.kind == .video ? 320 : 120)
                .background(Color.black)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private var infoCard: some View {
        VStack(spacing: 0) {
            infoRow(L10n.t("Format"), item.formatLabel)
            Divider()
            infoRow(L10n.t("Size"), formatBytes(item.fileSize))
            Divider()
            infoRow(L10n.t("Saved"), item.createdAt.formatted(date: .abbreviated, time: .shortened))
            Divider()
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.t("Source link"))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                Text(item.sourceURLString)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 9)
        }
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 9)
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            if item.kind == .video {
                Button {
                    saveToPhotos()
                } label: {
                    HStack(spacing: 8) {
                        if isSavingToPhotos {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .tint(.white)
                        } else {
                            Image(systemName: "photo.on.rectangle.angled")
                        }
                        Text(L10n.t("Save to Photos"))
                            .font(.system(size: 14, weight: .bold))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.orange))
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .disabled(isSavingToPhotos)
            }

            Button {
                Haptics.tap()
                showShare = true
            } label: {
                Label(L10n.t("Share / Export to Files"), systemImage: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(UIColor.secondarySystemGroupedBackground))
                    )
                    .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)

            Button(role: .destructive) {
                confirmDelete = true
            } label: {
                Label(L10n.t("Delete"), systemImage: "trash")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.red.opacity(0.1))
                    )
                    .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
        }
    }

    private var messageBinding: Binding<Bool> {
        Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )
    }

    private func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }

    private func saveToPhotos() {
        guard item.kind == .video else {
            showShare = true
            return
        }
        isSavingToPhotos = true
        let url = fileURL
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async {
                    isSavingToPhotos = false
                    message = L10n.t("Allow SnapBox to add to Photos in Settings to save this file.")
                }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
            } completionHandler: { success, error in
                DispatchQueue.main.async {
                    isSavingToPhotos = false
                    if success {
                        Haptics.success()
                        message = L10n.t("Saved to Photos.")
                    } else {
                        message = error?.localizedDescription ?? L10n.t("Could not save to Photos. Try sharing the file instead.")
                    }
                }
            }
        }
    }
}
