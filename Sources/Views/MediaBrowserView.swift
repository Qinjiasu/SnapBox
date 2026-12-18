import SwiftUI
import WebKit
import UIKit

/// Sheet target for the built-in browser (optionally starting on a pasted web address).
struct BrowserTarget: Identifiable {
    let id = UUID()
    let url: URL?
}

/// One public media resource the browser spotted on a page.
struct SniffedMedia: Identifiable, Equatable {
    let id: UUID
    let url: URL
    let kind: String
    let pageTitle: String

    init(id: UUID = UUID(), url: URL, kind: String, pageTitle: String) {
        self.id = id
        self.url = url
        self.kind = kind
        self.pageTitle = pageTitle
    }

    var mediaKind: MediaKind { kind == "audio" ? .audio : .video }
    var isHLS: Bool { kind == "hls" }

    var badge: String {
        switch kind {
        case "hls": return "HLS"
        case "audio": return "M4A"
        default: return "MP4"
        }
    }
}

/// The compliant built-in light browser: a plain WKWebView plus a generic listener that
/// lists public MP4 / M4A / HLS resources that the page itself played or requested.
/// No site-specific parsing scripts and no DRM handling.
struct MediaBrowserView: View {
    let initialURL: URL?

    @EnvironmentObject private var store: ShortcutStore
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var library: OfflineLibraryStore
    @EnvironmentObject private var downloads: DownloadManager
    @Environment(\.dismiss) private var dismiss

    @StateObject private var model = BrowserModel()
    @State private var addressText = ""
    @State private var sniffed: [SniffedMedia] = []
    @State private var panelExpanded = true
    @State private var showPaywall = false
    @State private var notice: String?
    @State private var didLoadInitial = false

    private let maxSniffed = 60

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                browserBar

                if model.isLoading {
                    ProgressView(value: max(model.progress, 0.02))
                        .progressViewStyle(.linear)
                        .tint(.orange)
                }

                ZStack {
                    WebViewContainer(model: model)
                        .background(Color(uiColor: .systemBackground))
                    if model.pageURL == nil && !model.isLoading {
                        startHint
                    }
                }

                sniffPanel
                complianceFooter
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(L10n.t("Built-in Browser"))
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
            .alert(L10n.t("Notice"), isPresented: noticeBinding) {
                Button(L10n.t("OK"), role: .cancel) { notice = nil }
            } message: {
                Text(notice ?? "")
            }
        }
        .appAppearance()
        .onAppear {
            model.onMedia = { media in add(media) }
            if !didLoadInitial {
                didLoadInitial = true
                if let initialURL {
                    addressText = initialURL.absoluteString
                    model.load(initialURL)
                }
            }
        }
        .onDisappear {
            model.onMedia = nil
            model.tearDown()
        }
        .onChange(of: model.pageURL) { _, newValue in
            if let newValue {
                addressText = newValue.absoluteString
            }
        }
    }

    // MARK: - Top bar

    private var browserBar: some View {
        HStack(spacing: 8) {
            Button { model.goBack() } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 24, height: 30)
            }
            .disabled(!model.canGoBack)

            Button { model.goForward() } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 24, height: 30)
            }
            .disabled(!model.canGoForward)

            Button { model.reload() } label: {
                Image(systemName: model.isLoading ? "xmark" : "arrow.clockwise")
                    .frame(width: 24, height: 30)
            }

            TextField(L10n.t("https://example.com"), text: $addressText)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit { openAddress(addressText) }
                .font(.system(size: 13))
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(uiColor: .tertiarySystemFill))
                )

            Button { openAddress(addressText) } label: {
                Image(systemName: "arrow.right.circle.fill")
                    .foregroundStyle(.orange)
                    .frame(width: 26, height: 30)
            }

            bookmarksMenu
        }
        .font(.system(size: 14, weight: .semibold))
        .foregroundStyle(.primary)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
    }

    private var bookmarksMenu: some View {
        Menu {
            Section(L10n.t("Bookmarks from your box")) {
                ForEach(store.items) { item in
                    Button {
                        if let url = item.resolvedURL {
                            addressText = url.absoluteString
                            model.load(url)
                        }
                    } label: {
                        Label(item.title, systemImage: item.symbolName)
                    }
                }
            }
        } label: {
            Image(systemName: "bookmark.fill")
                .foregroundStyle(.orange)
                .frame(width: 24, height: 30)
        }
    }

    private var startHint: some View {
        VStack(spacing: 10) {
            Image(systemName: "safari")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(.tertiary)
            Text(L10n.t("Enter an authorized web address above or pick a bookmark."))
                .font(.system(size: 13, weight: .semibold))
                .multilineTextAlignment(.center)
            Text(L10n.t("Play media on the page and public MP4 / M4A / HLS resources will be listed below for one-tap saving."))
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 28)
        .allowsHitTesting(false)
    }

    // MARK: - Sniffed panel

    private var sniffPanel: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    panelExpanded.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .foregroundStyle(.orange)
                    Text(L10n.f("Media found (%lld)", sniffed.count))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: panelExpanded ? "chevron.down" : "chevron.up")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if panelExpanded {
                if sniffed.isEmpty {
                    Text(L10n.t("Play media on the page and public MP4 / M4A / HLS resources will be listed here."))
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 10)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(sniffed) { media in
                                sniffRow(media)
                                Divider().padding(.leading, 14)
                            }
                        }
                    }
                    .frame(maxHeight: 170)
                }
            }
        }
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .overlay(alignment: .top) { Divider() }
    }

    private func sniffRow(_ media: SniffedMedia) -> some View {
        HStack(spacing: 10) {
            Text(media.badge)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(badgeColor(media))
                )

            VStack(alignment: .leading, spacing: 1) {
                Text(media.pageTitle.isEmpty ? media.url.lastPathComponent : media.pageTitle)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                Text(media.url.absoluteString)
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 6)

            Button {
                save(media)
            } label: {
                Text(L10n.t("Save"))
                    .font(.system(size: 11.5, weight: .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.orange.opacity(0.14)))
                    .foregroundStyle(.orange)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private func badgeColor(_ media: SniffedMedia) -> Color {
        if media.isHLS { return .purple }
        return media.mediaKind == .audio ? .teal : .orange
    }

    private var complianceFooter: some View {
        Text(L10n.t("Save only public media you are authorized to keep. No DRM bypass; encrypted streams are not supported."))
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .overlay(alignment: .top) { Divider() }
    }

    private var noticeBinding: Binding<Bool> {
        Binding(
            get: { notice != nil },
            set: { if !$0 { notice = nil } }
        )
    }

    // MARK: - Actions

    private func openAddress(_ raw: String) {
        guard let url = MediaLink.normalize(raw) else {
            notice = L10n.t("This link cannot be opened. Paste an authorized http(s) media link.")
            return
        }
        addressText = url.absoluteString
        model.load(url)
    }

    private func add(_ media: SniffedMedia) {
        guard !sniffed.contains(where: { $0.url.absoluteString == media.url.absoluteString }) else { return }
        sniffed.insert(media, at: 0)
        if sniffed.count > maxSniffed {
            sniffed.removeLast(sniffed.count - maxSniffed)
        }
        panelExpanded = true
    }

    private func canStartDownload() -> Bool {
        let total = library.items.count + downloads.activeCount
        if !storeManager.isPro && total >= SnapBoxLimits.freeOfflineLimit {
            showPaywall = true
            return false
        }
        return true
    }

    private func save(_ media: SniffedMedia) {
        guard canStartDownload() else { return }
        guard media.url.scheme?.lowercased() == "https" else {
            notice = L10n.t("Please use an https link.")
            return
        }
        Haptics.tap()
        downloads.start(url: media.url,
                        title: media.pageTitle.isEmpty ? nil : media.pageTitle,
                        kind: media.mediaKind,
                        isHLS: media.isHLS)
        notice = L10n.t("Added to downloads. Open the Offline Library tab to follow its progress.")
    }
}

// MARK: - WKWebView wrapper

struct WebViewContainer: UIViewRepresentable {
    let model: BrowserModel

    func makeUIView(context: Context) -> WKWebView {
        model.webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

/// Owns the WKWebView, observes its progress and receives the generic media messages.
@MainActor
final class BrowserModel: NSObject, ObservableObject {
    let webView: WKWebView

    @Published var isLoading = false
    @Published var progress: Double = 0
    @Published var pageURL: URL?
    @Published var pageTitle = ""
    @Published var canGoBack = false
    @Published var canGoForward = false

    var onMedia: ((SniffedMedia) -> Void)?

    private var observations: [NSKeyValueObservation] = []

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.websiteDataStore = .default()

        let controller = WKUserContentController()
        controller.addUserScript(WKUserScript(source: BrowserModel.snifferScript,
                                               injectionTime: .atDocumentStart,
                                               forMainFrameOnly: false))
        configuration.userContentController = controller

        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        controller.add(self, name: "snapMedia")
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true

        observations.append(webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
            let value = view.estimatedProgress
            Task { @MainActor in self?.progress = value }
        })
        observations.append(webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
            let value = view.isLoading
            Task { @MainActor in self?.isLoading = value }
        })
    }

    func load(_ url: URL) {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        webView.load(request)
    }

    func goBack() {
        webView.goBack()
    }

    func goForward() {
        webView.goForward()
    }

    func reload() {
        if webView.isLoading {
            webView.stopLoading()
        } else if webView.url != nil {
            webView.reload()
        } else if let pageURL {
            load(pageURL)
        }
    }

    func tearDown() {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "snapMedia")
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
        webView.stopLoading()
        observations.removeAll()
    }

    private func syncState() {
        pageURL = webView.url
        pageTitle = webView.title ?? ""
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
    }

    // MARK: - Generic media listener

    /// Injected into every page: watches <video>/<audio> elements, play events, XHR / fetch
    /// URLs and resource timing entries. Only generic http(s) media URLs are reported.
    /// Elements that expose `mediaKeys` (EME / DRM) are skipped on purpose.
    static let snifferScript = #"""
    (function () {
      if (window.__snapboxHooked) { return; }
      window.__snapboxHooked = true;
      var seen = {};
      function classify(raw) {
        try {
          var u = String(raw || '');
          if (!/^https?:\/\//i.test(u)) { return null; }
          var clean = u.split('#')[0];
          if (/\.m3u8(\?|$)|mime=application%2Fx-mpegurl|format=m3u8/i.test(clean)) { return 'hls'; }
          if (/\.mp4(\?|$)|\.m4v(\?|$)|\.mov(\?|$)|mime=video%2Fmp4/i.test(clean)) { return 'video'; }
          if (/\.m4a(\?|$)|\.mp3(\?|$)|\.aac(\?|$)|\.wav(\?|$)|mime=audio%2F/i.test(clean)) { return 'audio'; }
          return null;
        } catch (e) { return null; }
      }
      function report(raw, source) {
        var u = String(raw || '');
        var kind = classify(u);
        if (!kind || seen[u]) { return; }
        seen[u] = true;
        try {
          window.webkit.messageHandlers.snapMedia.postMessage({
            url: u,
            kind: kind,
            source: source || '',
            title: document.title || ''
          });
        } catch (e) {}
      }
      function scanElement(el) {
        if (!el || !el.tagName) { return; }
        var tag = el.tagName;
        if (tag === 'VIDEO' || tag === 'AUDIO') {
          if (el.mediaKeys) { return; }
          if (el.src) { report(el.src, tag.toLowerCase()); }
          var sources = el.querySelectorAll ? el.querySelectorAll('source') : [];
          for (var i = 0; i < sources.length; i++) {
            if (sources[i].src) { report(sources[i].src, 'source'); }
          }
        }
      }
      function scanTree(root) {
        if (!root || !root.querySelectorAll) { return; }
        scanElement(root);
        var nodes = root.querySelectorAll('video, audio');
        for (var i = 0; i < nodes.length; i++) { scanElement(nodes[i]); }
      }
      try {
        new MutationObserver(function (mutations) {
          mutations.forEach(function (m) {
            m.addedNodes.forEach(function (node) { scanTree(node); });
          });
        }).observe(document.documentElement, { childList: true, subtree: true });
      } catch (e) {}
      ['play', 'loadstart', 'loadedmetadata', 'durationchange'].forEach(function (evt) {
        document.addEventListener(evt, function (e) {
          var t = e.target;
          if (t && (t.tagName === 'VIDEO' || t.tagName === 'AUDIO')) {
            if (t.mediaKeys) { return; }
            if (t.currentSrc) { report(t.currentSrc, 'playback'); }
            if (t.src) { report(t.src, 'playback'); }
          }
        }, true);
      });
      try {
        var origOpen = XMLHttpRequest.prototype.open;
        XMLHttpRequest.prototype.open = function () {
          try {
            var u = arguments[1];
            if (u) { report(new URL(String(u), location.href).href, 'xhr'); }
          } catch (e) {}
          return origOpen.apply(this, arguments);
        };
      } catch (e) {}
      try {
        var origFetch = window.fetch;
        if (origFetch) {
          window.fetch = function (input) {
            try {
              var u = (typeof input === 'string') ? input : (input && input.url);
              if (u) { report(new URL(String(u), location.href).href, 'fetch'); }
            } catch (e) {}
            return origFetch.apply(this, arguments);
          };
        }
      } catch (e) {}
      setInterval(function () {
        try {
          var entries = performance.getEntriesByType('resource');
          for (var i = 0; i < entries.length; i++) { report(entries[i].name, 'resource'); }
          scanTree(document);
        } catch (e) {}
      }, 1500);
    })();
    """#
}

extension BrowserModel: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
        syncState()
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        syncState()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        progress = 1
        syncState()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        isLoading = false
        syncState()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        isLoading = false
        syncState()
    }

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel)
            return
        }
        let scheme = url.scheme?.lowercased() ?? ""
        if ["http", "https", "about", "data", "blob"].contains(scheme) {
            decisionHandler(.allow)
        } else {
            decisionHandler(.cancel)
        }
    }
}

extension BrowserModel: WKUIDelegate {
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }
}

extension BrowserModel: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "snapMedia",
              let body = message.body as? [String: Any],
              let urlString = body["url"] as? String,
              let url = URL(string: urlString),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else { return }
        let kind = (body["kind"] as? String) ?? "video"
        let title = (body["title"] as? String) ?? ""
        onMedia?(SniffedMedia(url: url, kind: kind, pageTitle: title))
    }
}
