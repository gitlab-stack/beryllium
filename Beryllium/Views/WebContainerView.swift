// web container view - hosts a wkwebview that wraps the configured website
// this is the core of beryllium: a native container instead of opening safari

import SwiftUI
import WebKit

struct WebContainerView: View {
    let site: WebSite
    @Environment(\.dismiss) private var dismiss
    @State private var canGoBack = false
    @State private var canGoForward = false
    @State private var isLoading = true
    @State private var currentURL: String = ""
    @State private var showingEditSheet = false
    @State private var showControls: Bool
    @State private var showingShareSheet = false
    @State private var showGestureHint = false

    init(site: WebSite) {
        self.site = site
        // full screen mode starts with the toolbar hidden
        _showControls = State(initialValue: !site.enableFullScreen)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // the webview fills the entire screen
            WebView(
                site: site,
                canGoBack: $canGoBack,
                canGoForward: $canGoForward,
                isLoading: $isLoading,
                currentURL: $currentURL,
                onThreeFingerTap: {
                    // three-finger tap toggles the control bar visibility
                    withAnimation(.easeInOut(duration: 0.25)) {
                        showControls.toggle()
                        showGestureHint = false
                    }
                }
            )
            .ignoresSafeArea(site.enableFullScreen ? .all : .init())

            // one-time hint so the hidden toolbar can be found again
            if showGestureHint {
                Text("tap with three fingers to show controls")
                    .font(.footnote.weight(.medium))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 24)
                    .transition(.opacity)
                    .allowsHitTesting(false)
            }

            // floating navigation bar at the bottom
            if showControls {
                HStack(spacing: 24) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                    }

                    Spacer()

                    Button {
                        NotificationCenter.default.post(name: .webViewGoBack, object: nil)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.title3)
                    }
                    .disabled(!canGoBack)

                    Button {
                        NotificationCenter.default.post(name: .webViewGoForward, object: nil)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.title3)
                    }
                    .disabled(!canGoForward)

                    Button {
                        NotificationCenter.default.post(name: .webViewReload, object: nil)
                    } label: {
                        Image(systemName: isLoading ? "xmark" : "arrow.clockwise")
                            .font(.title3)
                    }

                    Button { showingShareSheet = true } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.title3)
                    }

                    Spacer()

                    Button { showingEditSheet = true } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .statusBarHidden(site.enableFullScreen)
        .onAppear {
            guard site.enableFullScreen else { return }
            showGestureHint = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                withAnimation(.easeOut(duration: 0.4)) { showGestureHint = false }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            SiteEditorView(mode: .edit(site))
        }
        .sheet(isPresented: $showingShareSheet) {
            AddToHomeScreenView(site: site)
        }
        .modifier(OrientationLockModifier(lock: site.orientationLock))
    }
}

// guided view for adding a home screen shortcut.
// recommended: a shortcuts app shortcut running the "open site" action, which
// opens beryllium with no prompt. fallback: a web clip configuration profile,
// which works but ios asks "open in beryllium?" on every launch.
struct AddToHomeScreenView: View {
    let site: WebSite
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var server = LocalServer()

    private var iconImage: Image {
        Image(uiImage: ShortcutManager.iconImage(for: site, side: 512))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    SiteIconView(site: site, size: 80)
                        .padding(.top, 24)

                    Text(site.name)
                        .font(.title2.bold())

                    Text("add a home screen shortcut that opens this site directly in beryllium")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)

                    // recommended: shortcuts app
                    VStack(alignment: .leading, spacing: 12) {
                        Text("with the shortcuts app")
                            .font(.headline)
                        step(1, "optional: save the icon below to photos to use it for the shortcut")
                        step(2, "in **shortcuts**, tap **+**, add the **open site** action from beryllium and pick **\(site.name)**")
                        step(3, "tap the shortcut name → **add to home screen**, then set the name and icon")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 32)

                    VStack(spacing: 10) {
                        Button {
                            if let url = URL(string: "shortcuts://create-shortcut") {
                                openURL(url)
                            }
                        } label: {
                            Label("open shortcuts", systemImage: "square.2.layers.3d")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                        ShareLink(item: iconImage, preview: SharePreview(site.name, image: iconImage)) {
                            Label("save icon", systemImage: "square.and.arrow.down")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }
                    .padding(.horizontal, 24)

                    Divider()
                        .padding(.horizontal, 24)
                        .padding(.vertical, 4)

                    // fallback: configuration profile
                    VStack(alignment: .leading, spacing: 8) {
                        Text("or install a profile")
                            .font(.headline)
                        Text("one tap, icon included — but ios asks \"open in beryllium?\" every time you launch it. after downloading, open **settings** → **profile downloaded** → **install**. remove it in settings → general → vpn & device management.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Button("download profile") {
                            downloadProfile()
                        }
                        .font(.subheadline.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("home screen shortcut")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("done") { dismiss() }
                }
            }
        }
        .onDisappear {
            server.stop()
        }
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(number)")
                .font(.footnote.bold())
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.accentColor))
            Text(text)
                .font(.subheadline)
        }
    }

    // serve the web clip profile on localhost and let safari download it.
    // the server is only needed for this one download; the installed web clip
    // points at beryllium:// and doesn't depend on it.
    private func downloadProfile() {
        guard let profile = ShortcutManager.generateProfile(for: site) else { return }
        server.start(data: profile, contentType: ShortcutManager.profileContentType) { port in
            guard let port = port else { return }
            if let url = URL(string: "http://localhost:\(port)") {
                UIApplication.shared.open(url)
            }
        }
    }
}

// notification names for controlling the webview from swiftui buttons
extension Notification.Name {
    static let webViewGoBack = Notification.Name("webViewGoBack")
    static let webViewGoForward = Notification.Name("webViewGoForward")
    static let webViewReload = Notification.Name("webViewReload")
}

// uiviewrepresentable wrapper around wkwebview
struct WebView: UIViewRepresentable {
    let site: WebSite
    @Binding var canGoBack: Bool
    @Binding var canGoForward: Bool
    @Binding var isLoading: Bool
    @Binding var currentURL: String
    var onThreeFingerTap: () -> Void = {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()

        // configure javascript preference
        let prefs = WKWebpagePreferences()
        prefs.allowsContentJavaScript = site.enableJavaScript
        config.defaultWebpagePreferences = prefs

        // allow inline media playback (important for video-heavy sites)
        config.allowsInlineMediaPlayback = site.allowInlineMedia
        config.mediaTypesRequiringUserActionForPlayback = []

        // three-finger tap detection inside the page. the page receives the
        // touches, so a native recognizer alone can miss them. the script runs
        // in its own content world, apart from the site's scripts, and still
        // works when the site's javascript is turned off.
        config.userContentController.addUserScript(WKUserScript(
            source: Self.threeFingerTapScript,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false,
            in: .defaultClient
        ))
        config.userContentController.add(
            WeakScriptMessageHandler(context.coordinator),
            contentWorld: .defaultClient,
            name: Self.gestureMessageName
        )

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true

        // native three-finger recognizer as a backup to the page script
        let threeFingerTap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleThreeFingerTap)
        )
        threeFingerTap.numberOfTouchesRequired = 3
        threeFingerTap.cancelsTouchesInView = false
        threeFingerTap.delegate = context.coordinator
        webView.addGestureRecognizer(threeFingerTap)

        // set custom user agent if configured
        if !site.userAgent.isEmpty {
            webView.customUserAgent = site.userAgent
        }

        // observe navigation state changes
        context.coordinator.observe(webView)

        // subscribe to navigation control notifications
        context.coordinator.subscribeToControls(webView)

        // load the initial url
        if let url = site.url {
            webView.load(URLRequest(url: url))
        }

        return webView
    }

    static let gestureMessageName = "berylliumGesture"

    // fires once all fingers lift, if exactly three were down and the touch
    // was short (a tap, not a hold or a three-finger swipe)
    static let threeFingerTapScript = """
    (function () {
        var maxTouches = 0, startTime = 0;
        function onStart(e) {
            if (startTime === 0) { startTime = Date.now(); }
            maxTouches = Math.max(maxTouches, e.touches.length);
        }
        function onEnd(e) {
            if (e.touches.length !== 0) { return; }
            if (maxTouches === 3 && Date.now() - startTime < 500) {
                window.webkit.messageHandlers.\(gestureMessageName).postMessage("threeFingerTap");
            }
            maxTouches = 0; startTime = 0;
        }
        var opts = { capture: true, passive: true };
        window.addEventListener("touchstart", onStart, opts);
        window.addEventListener("touchend", onEnd, opts);
        window.addEventListener("touchcancel", onEnd, opts);
    })();
    """

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // keep the coordinator's callbacks current; the webview manages its own state
        context.coordinator.parent = self
    }

    class Coordinator: NSObject, WKNavigationDelegate, UIGestureRecognizerDelegate, WKScriptMessageHandler {
        var parent: WebView
        private var lastToggle = Date.distantPast
        private var observations: [NSKeyValueObservation] = []
        private var notificationTokens: [Any] = []

        init(_ parent: WebView) {
            self.parent = parent
        }

        deinit {
            observations.removeAll()
            notificationTokens.forEach { NotificationCenter.default.removeObserver($0) }
        }

        // kvo on webview properties to update swiftui state
        func observe(_ webView: WKWebView) {
            observations = [
                webView.observe(\.canGoBack) { [weak self] wv, _ in
                    DispatchQueue.main.async { self?.parent.canGoBack = wv.canGoBack }
                },
                webView.observe(\.canGoForward) { [weak self] wv, _ in
                    DispatchQueue.main.async { self?.parent.canGoForward = wv.canGoForward }
                },
                webView.observe(\.isLoading) { [weak self] wv, _ in
                    DispatchQueue.main.async { self?.parent.isLoading = wv.isLoading }
                },
                webView.observe(\.url) { [weak self] wv, _ in
                    DispatchQueue.main.async { self?.parent.currentURL = wv.url?.absoluteString ?? "" }
                }
            ]
        }

        @objc func handleThreeFingerTap() {
            toggleControls()
        }

        func userContentController(_ userContentController: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard message.name == WebView.gestureMessageName else { return }
            toggleControls()
        }

        // the page script and the native recognizer can both see the same
        // tap; ignore the second one so the toolbar doesn't flip back
        private func toggleControls() {
            let now = Date()
            guard now.timeIntervalSince(lastToggle) > 0.6 else { return }
            lastToggle = now
            parent.onThreeFingerTap()
        }

        // let the three-finger tap fire alongside wkwebview's own recognizers
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }

        // listen for navigation button taps sent via notificationcenter
        func subscribeToControls(_ webView: WKWebView) {
            notificationTokens = [
                NotificationCenter.default.addObserver(
                    forName: .webViewGoBack, object: nil, queue: .main
                ) { _ in webView.goBack() },
                NotificationCenter.default.addObserver(
                    forName: .webViewGoForward, object: nil, queue: .main
                ) { _ in webView.goForward() },
                NotificationCenter.default.addObserver(
                    forName: .webViewReload, object: nil, queue: .main
                ) { _ in
                    if webView.isLoading { webView.stopLoading() }
                    else { webView.reload() }
                }
            ]
        }

        // handle stikjit url scheme if enabled
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            if let url = navigationAction.request.url,
               parent.site.enableStikJIT,
               url.scheme == "stikjit" {
                await MainActor.run {
                    UIApplication.shared.open(url)
                }
                return .cancel
            }
            return .allow
        }
    }
}

// WKUserContentController keeps a strong reference to its message handlers;
// this wrapper stops it from keeping the coordinator (and webview) alive
final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?

    init(_ target: WKScriptMessageHandler) {
        self.target = target
    }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}
