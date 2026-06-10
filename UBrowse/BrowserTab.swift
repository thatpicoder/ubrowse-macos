//
//  BrowserTab.swift
//  UBrowse
//
//  Created by dylan on 6/6/26.
//

import WebKit

class BrowserTab: NSObject, WKNavigationDelegate, WKUIDelegate {

    let webView: WKWebView
    var currentURL: String = ""
    var title: String = "New Tab"
    var onTitleChange: ((String) -> Void)?
    var onURLChange: ((String) -> Void)?
    var onStatusMessage: ((String) -> Void)?
    var onHistoryEntry: ((String, String) -> Void)?

    init(configuration: WKWebViewConfiguration) {
        self.webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        webView.navigationDelegate = self
        webView.uiDelegate = self
    }

    func navigate(to urlString: String) {
        if urlString == "ubrowse://flap" {
            webView.loadHTMLString(flappyBirdHTML, baseURL: nil)
            currentURL = urlString
            onURLChange?(urlString)
            return
        }
        var finalURL = urlString
        if !finalURL.contains("://") {
            finalURL = "https://" + finalURL
        }
        if let url = URL(string: finalURL) {
            webView.load(URLRequest(url: url))
            currentURL = finalURL
            onURLChange?(finalURL)
        }
    }

    func goBack() {
        if webView.canGoBack { webView.goBack() }
    }

    func goForward() {
        if webView.canGoForward { webView.goForward() }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let url = webView.url?.absoluteString ?? ""
        currentURL = url
        onURLChange?(url)
        let pageTitle = webView.title ?? "New Tab"
        title = pageTitle.isEmpty ? "New Tab" : pageTitle
        onTitleChange?(title)
        if !url.isEmpty && !url.hasPrefix("ubrowse://") {
            onHistoryEntry?(url, title)
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        onStatusMessage?("Loading...")
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        onStatusMessage?("Error: \(error.localizedDescription)")
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let nsError = error as NSError
        if nsError.code == NSURLErrorCancelled { return }
        onStatusMessage?("Failed to load: \(error.localizedDescription)")
    }

    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            NotificationCenter.default.post(name: .openNewTab, object: nil, userInfo: ["url": url.absoluteString])
        }
        return nil
    }
}

extension Notification.Name {
    static let openNewTab = Notification.Name("UBrowseOpenNewTab")
}
