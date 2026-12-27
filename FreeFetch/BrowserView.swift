import SwiftUI
import WebKit

struct BrowserView: UIViewRepresentable {
    @Binding var address: String
    @Binding var detectedVideoURL: URL?

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 0.035, green: 0.055, blue: 0.065, alpha: 1)
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        if let url = URL(string: normalized(address)), url != web.url {
            web.load(URLRequest(url: url))
        }
    }

    private func normalized(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.contains("://") { return trimmed }
        return "https://" + trimmed
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var parent: BrowserView
        init(_ parent: BrowserView) { self.parent = parent }

        func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            let mime = navigationResponse.response.mimeType?.lowercased() ?? ""
            let url = navigationResponse.response.url
            if navigationResponse.canShowMIMEType == false ||
                mime.hasPrefix("video/") || ["mp4", "mov", "m4v"].contains(url?.pathExtension.lowercased() ?? "") {
                if let url { parent.detectedVideoURL = url }
                decisionHandler(.cancel)
            } else {
                decisionHandler(.allow)
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.address = webView.url?.absoluteString ?? parent.address
        }
    }
}
