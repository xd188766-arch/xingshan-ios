import SwiftUI
import WebKit

@main
struct XingShanApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .ignoresSafeArea(.container, edges: .bottom)
        }
    }
}

/// 一个最小但完整的 App 壳：全屏 WKWebView 加载线上页面。
/// 页面里的 localStorage / Cookie 都会持久化，等于原生 App 的"记住登录"。
struct ContentView: UIViewRepresentable {
    static let entry = URL(string: "https://steam-gdufe.netlify.app/index.html")!

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.defaultWebpagePreferences.allowsContentJavaScript = true
        cfg.preferences.javaScriptCanOpenWindowsAutomatically = true
        cfg.websiteDataStore = .default()

        let web = WKWebView(frame: .zero, configuration: cfg)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = false
        web.scrollView.bounces = false
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 0.027, green: 0.039, blue: 0.075, alpha: 1)
        web.scrollView.backgroundColor = web.backgroundColor

        if #available(iOS 16.4, *) { web.isInspectable = false }
        web.load(URLRequest(url: Self.entry))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        /// 只放行自家域名的内嵌跳转，其余（学校登录页等）交给系统 Safari
        private let sameHost = "steam-gdufe.netlify.app"

        func webView(_ web: WKWebView,
                     decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { return decisionHandler(.allow) }
            if url.host == sameHost || url.scheme == "about" { return decisionHandler(.allow) }
            if action.navigationType == .linkActivated {
                UIApplication.shared.open(url)
                return decisionHandler(.cancel)
            }
            decisionHandler(.allow)
        }

        func webView(_ web: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            retryIfOffline(web)
        }

        func webView(_ web: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            retryIfOffline(web)
        }

        private func retryIfOffline(_ web: WKWebView) {
            let html = """
            <meta name="viewport" content="width=device-width,initial-scale=1">
            <body style="margin:0;background:#070a13;color:#e9ecf7;font:16px -apple-system;
                         display:flex;align-items:center;justify-content:center;height:100vh">
              <div style="text-align:center">
                <p style="font-size:20px;font-weight:700">网络不通</p>
                <p style="color:#9aa3bd">连上网络后重新打开</p>
              </div>
            </body>
            """
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                web.loadHTMLString(html, baseURL: nil)
            }
        }

        func webView(_ web: WKWebView,
                     runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping () -> Void) { completionHandler() }
    }
}
