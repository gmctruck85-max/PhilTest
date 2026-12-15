// PhilTest : la page du boîtier PhilTest dans une app iPhone plein écran.
// Adresse par défaut : https://192.168.4.1/ (Wi-Fi « PhilTest »). Appui long à deux doigts : changer l'adresse.
import SwiftUI
import UIKit
import WebKit

@main
struct PhilTestApp: App {
    var body: some Scene {
        WindowGroup {
            WebScreen()
                .ignoresSafeArea()
                .preferredColorScheme(.dark)
        }
    }
}

struct WebScreen: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> WebController { WebController() }
    func updateUIViewController(_ controller: WebController, context: Context) {}
}

final class WebController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
    static let defaultAddress = "https://192.168.4.1/"
    static let background = UIColor(red: 0x0e / 255.0, green: 0x10 / 255.0, blue: 0x13 / 255.0, alpha: 1)

    private var webView: WKWebView!
    private let overlay = UIView()
    private let message = UILabel()
    private var destinations: [ObjectIdentifier: URL] = [:]
    private var ready: [URL] = []
    private var sharing = false

    private var address: String {
        get { UserDefaults.standard.string(forKey: "adresse") ?? Self.defaultAddress }
        set { UserDefaults.standard.set(newValue, forKey: "adresse") }
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        view.backgroundColor = Self.background

        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.websiteDataStore = .default()
        // La page reconnaît l'app par « PhilTestApp/ » (classe « app » dans index.html).
        config.applicationNameForUserAgent = "Mobile/15E148 PhilTestApp/1.0"
        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = Self.background
        webView.scrollView.backgroundColor = Self.background
        // Comme Safari plein écran : la page gère encoche et barre du bas avec env(safe-area-inset-*).
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = true
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)
        pin(webView)

        let refresh = UIRefreshControl()
        refresh.tintColor = .white
        refresh.addTarget(self, action: #selector(pullToRefresh(_:)), for: .valueChanged)
        webView.scrollView.refreshControl = refresh

        let press = UILongPressGestureRecognizer(target: self, action: #selector(twoFingerPress(_:)))
        press.numberOfTouchesRequired = 2
        press.minimumPressDuration = 1.0
        webView.addGestureRecognizer(press)

        buildOverlay()
        load()
    }

    // Écran toujours allumé tant que l'app est ouverte (Safari ne peut pas le garantir).
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIApplication.shared.isIdleTimerDisabled = true
    }

    private func pin(_ v: UIView) {
        NSLayoutConstraint.activate([
            v.topAnchor.constraint(equalTo: view.topAnchor),
            v.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            v.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            v.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    private func buildOverlay() {
        overlay.backgroundColor = Self.background
        overlay.isHidden = true
        overlay.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(overlay)
        pin(overlay)

        message.numberOfLines = 0
        message.textAlignment = .center
        message.textColor = .white
        message.font = .preferredFont(forTextStyle: .body)

        let retry = UIButton(type: .system)
        retry.setTitle("Réessayer", for: .normal)
        retry.titleLabel?.font = .preferredFont(forTextStyle: .title2)
        retry.tintColor = UIColor(red: 1, green: 0.69, blue: 0, alpha: 1)
        retry.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)

        let change = UIButton(type: .system)
        change.setTitle("Changer l'adresse", for: .normal)
        change.titleLabel?.font = .preferredFont(forTextStyle: .body)
        change.addTarget(self, action: #selector(askAddress), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [message, retry, change])
        stack.axis = .vertical
        stack.spacing = 24
        stack.translatesAutoresizingMaskIntoConstraints = false
        overlay.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: overlay.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: overlay.trailingAnchor, constant: -28),
        ])
    }

    // MARK: Chargement

    private func load() {
        overlay.isHidden = true
        guard let url = URL(string: address) else { askAddress(); return }
        webView.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8))
    }

    @objc private func retryTapped() { load() }

    @objc private func pullToRefresh(_ sender: UIRefreshControl) {
        if webView.url == nil { load() } else { webView.reload() }
        sender.endRefreshing()
    }

    @objc private func twoFingerPress(_ g: UILongPressGestureRecognizer) {
        if g.state == .began { askAddress() }
    }

    @objc private func askAddress() {
        let a = UIAlertController(title: "Adresse du boîtier",
                                  message: "Boîtier : https://192.168.4.1/\nSimulateur : https://IP-DU-PC:8443",
                                  preferredStyle: .alert)
        a.addTextField { f in
            f.text = self.address
            f.keyboardType = .URL
            f.autocapitalizationType = .none
            f.autocorrectionType = .no
            f.clearButtonMode = .whileEditing
        }
        a.addAction(UIAlertAction(title: "Annuler", style: .cancel))
        a.addAction(UIAlertAction(title: "Par défaut", style: .default) { _ in
            self.address = Self.defaultAddress
            self.load()
        })
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            var t = (a.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty {
                if !t.contains("://") { t = "https://" + t }
                self.address = t
            }
            self.load()
        })
        show(a)
    }

    private func show(_ vc: UIViewController) {
        var top: UIViewController = self
        while let p = top.presentedViewController { top = p }
        vc.popoverPresentationController?.sourceView = view
        vc.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        top.present(vc, animated: true)
    }

    // MARK: WKNavigationDelegate

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let e = error as NSError
        if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled { return }
        if e.domain == "WebKitErrorDomain" && e.code == 102 { return }   // chargement remplacé par un téléchargement
        message.text = "Le boîtier ne répond pas à\n\(address)\n\nVérifie que l'iPhone est sur le Wi-Fi « PhilTest » et que le boîtier est allumé.\n\n(\(e.localizedDescription))"
        overlay.isHidden = false
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        overlay.isHidden = true
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    // Certificat du boîtier (autorité locale PhilTest) accepté sur le réseau local seulement.
    // Mot de passe HTTP (page /update) demandé dans une boîte.
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge,
                 completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let space = challenge.protectionSpace
        switch space.authenticationMethod {
        case NSURLAuthenticationMethodServerTrust:
            if let trust = space.serverTrust, Self.isLocal(space.host) {
                completionHandler(.useCredential, URLCredential(trust: trust))
            } else {
                completionHandler(.performDefaultHandling, nil)
            }
        case NSURLAuthenticationMethodHTTPBasic, NSURLAuthenticationMethodHTTPDigest:
            let a = UIAlertController(title: "Connexion", message: space.host, preferredStyle: .alert)
            a.addTextField { f in
                f.placeholder = "Utilisateur"
                f.autocapitalizationType = .none
                f.autocorrectionType = .no
            }
            a.addTextField { f in
                f.placeholder = "Mot de passe"
                f.isSecureTextEntry = true
            }
            a.addAction(UIAlertAction(title: "Annuler", style: .cancel) { _ in
                completionHandler(.cancelAuthenticationChallenge, nil)
            })
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                let user = a.textFields?[0].text ?? ""
                let pass = a.textFields?[1].text ?? ""
                completionHandler(.useCredential, URLCredential(user: user, password: pass, persistence: .forSession))
            })
            show(a)
        default:
            completionHandler(.performDefaultHandling, nil)
        }
    }

    static func isLocal(_ host: String) -> Bool {
        if host == "localhost" || host.hasSuffix(".local") { return true }
        let p = host.split(separator: ".").compactMap { Int($0) }
        guard p.count == 4 else { return false }
        return p[0] == 10 || (p[0] == 192 && p[1] == 168) || (p[0] == 172 && (16...31).contains(p[1]))
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if navigationAction.shouldPerformDownload { decisionHandler(.download); return }
        // Liens vers Internet (ex. philippesavignac.com) : dans Safari, pas dans l'app.
        if let url = navigationAction.request.url, let scheme = url.scheme?.lowercased(),
           navigationAction.targetFrame?.isMainFrame ?? true {
            let host = url.host ?? ""
            if (scheme == "http" || scheme == "https") && !host.isEmpty && !Self.isLocal(host) {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            if scheme == "mailto" || scheme == "tel" || scheme == "maps" {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        decisionHandler(navigationResponse.canShowMIMEType ? .allow : .download)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
    }

    // MARK: Téléchargements (CSV, GPX, enregistrements) → feuille de partage

    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                  suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let name = suggestedFilename.isEmpty ? "philtest.txt" : suggestedFilename
        let url = dir.appendingPathComponent(name)
        destinations[ObjectIdentifier(download)] = url
        completionHandler(url)
    }

    func downloadDidFinish(_ download: WKDownload) {
        if let url = destinations.removeValue(forKey: ObjectIdentifier(download)) { ready.append(url) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.shareReady() }
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        destinations.removeValue(forKey: ObjectIdentifier(download))
        let a = UIAlertController(title: "Téléchargement raté", message: error.localizedDescription, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default))
        show(a)
    }

    private func shareReady() {
        guard !sharing, !ready.isEmpty else { return }
        let files = ready
        ready = []
        sharing = true
        let vc = UIActivityViewController(activityItems: files, applicationActivities: nil)
        vc.completionWithItemsHandler = { [weak self] _, _, _, _ in
            self?.sharing = false
            self?.shareReady()
        }
        show(vc)
    }

    // MARK: WKUIDelegate (alert, confirm, prompt, liens target=_blank)

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil { webView.load(navigationAction.request) }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        show(a)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Annuler", style: .cancel) { _ in completionHandler(false) })
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        show(a)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                 defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (String?) -> Void) {
        let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        a.addTextField { $0.text = defaultText }
        a.addAction(UIAlertAction(title: "Annuler", style: .cancel) { _ in completionHandler(nil) })
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(a.textFields?.first?.text ?? "") })
        show(a)
    }
}
