//
//  BrowserWindowController.swift
//  UBrowse
//
//  Created by dylan on 6/6/26.
//

import Cocoa
import WebKit

class BrowserWindowController: NSObject, NSWindowDelegate {

    var window: NSWindow!
    private var addressBar: NSTextField!
    private var goButton: NSButton!
    private var backButton: NSButton!
    private var forwardButton: NSButton!
    private var newTabButton: NSButton!
    private var closeTabButton: NSButton!
    private var incognitoButton: NSButton!
    private var settingsButton: NSButton!
    private var tabBar: NSSegmentedControl!
    private var statusBar: NSTextField!
    private var webViewContainer: NSView!

    private var tabs: [BrowserTab] = []
    private var currentTabIndex: Int = -1
    private var adBlockRuleList: WKContentRuleList?
    private var settingsWindowController: SettingsWindowController?
    private var sharedConfiguration: WKWebViewConfiguration!
    var isIncognito: Bool = false

    private static var incognitoWindows: [BrowserWindowController] = []

    // thx street for helping with the NSWindow code, you're a peach!

    init(incognito: Bool = false) {
        super.init()
        let w = NSWindow(
            contentRect: NSRect(x: 100, y: 100, width: 1200, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        w.title = incognito ? "UBrowse Explorer 1.4 (Incognito)" : "UBrowse Explorer 1.4"
        w.delegate = self
        w.center()
        self.window = w
        self.isIncognito = incognito

        applyTheme()
        buildUI()
        setupWebViewConfiguration()

        NotificationCenter.default.addObserver(
            self, selector: #selector(handleOpenNewTab(_:)),
            name: .openNewTab, object: nil
        )

        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains([.command, .shift, .option]) && event.keyCode == 96 {
                self?.triggerEasterEgg()
                return nil
            }
            return event
        }

        w.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        if isIncognito {
            BrowserWindowController.incognitoWindows.removeAll { $0 === self }
        }
    }

    private func applyTheme() {
        let useDark = isIncognito ? true : Settings.shared.isDarkMode
        window?.appearance = NSAppearance(named: useDark ? .darkAqua : .aqua)
    }

    private func buildUI() {
        guard let contentView = window?.contentView else { return }

        let toolbar = NSView()
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(toolbar)

        backButton = NSButton(title: "◀", target: self, action: #selector(goBack))
        backButton.bezelStyle = .texturedRounded
        backButton.translatesAutoresizingMaskIntoConstraints = false
        toolbar.addSubview(backButton)

        forwardButton = NSButton(title: "▶", target: self, action: #selector(goForward))
        forwardButton.bezelStyle = .texturedRounded
        forwardButton.translatesAutoresizingMaskIntoConstraints = false
        toolbar.addSubview(forwardButton)

        addressBar = NSTextField()
        addressBar.placeholderString = "Enter URL or search..."
        addressBar.translatesAutoresizingMaskIntoConstraints = false
        addressBar.target = self
        addressBar.action = #selector(navigate)
        toolbar.addSubview(addressBar)

        goButton = NSButton(title: "Go", target: self, action: #selector(navigate))
        goButton.bezelStyle = .texturedRounded
        goButton.translatesAutoresizingMaskIntoConstraints = false
        toolbar.addSubview(goButton)

        newTabButton = NSButton(title: "+", target: self, action: #selector(newTab))
        newTabButton.bezelStyle = .texturedRounded
        newTabButton.translatesAutoresizingMaskIntoConstraints = false
        toolbar.addSubview(newTabButton)

        closeTabButton = NSButton(title: "✕", target: self, action: #selector(closeTab))
        closeTabButton.bezelStyle = .texturedRounded
        closeTabButton.translatesAutoresizingMaskIntoConstraints = false
        toolbar.addSubview(closeTabButton)

        incognitoButton = NSButton(title: "Incognito", target: self, action: #selector(openIncognitoWindow))
        incognitoButton.bezelStyle = .texturedRounded
        incognitoButton.translatesAutoresizingMaskIntoConstraints = false
        toolbar.addSubview(incognitoButton)

        settingsButton = NSButton(title: "⚙ Settings", target: self, action: #selector(openSettings))
        settingsButton.bezelStyle = .texturedRounded
        settingsButton.translatesAutoresizingMaskIntoConstraints = false
        toolbar.addSubview(settingsButton)

        tabBar = NSSegmentedControl()
        tabBar.segmentStyle = .texturedSquare
        tabBar.trackingMode = .selectOne
        tabBar.target = self
        tabBar.action = #selector(tabSelected)
        tabBar.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(tabBar)

        webViewContainer = NSView()
        webViewContainer.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(webViewContainer)

        statusBar = NSTextField(labelWithString: "Ready.")
        statusBar.translatesAutoresizingMaskIntoConstraints = false
        statusBar.font = .systemFont(ofSize: 11)
        statusBar.textColor = .secondaryLabelColor
        contentView.addSubview(statusBar)

        NSLayoutConstraint.activate([
            toolbar.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            toolbar.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            toolbar.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            toolbar.heightAnchor.constraint(equalToConstant: 30),

            backButton.leadingAnchor.constraint(equalTo: toolbar.leadingAnchor),
            backButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            backButton.widthAnchor.constraint(equalToConstant: 30),

            forwardButton.leadingAnchor.constraint(equalTo: backButton.trailingAnchor, constant: 4),
            forwardButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            forwardButton.widthAnchor.constraint(equalToConstant: 30),

            addressBar.leadingAnchor.constraint(equalTo: forwardButton.trailingAnchor, constant: 8),
            addressBar.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            addressBar.trailingAnchor.constraint(equalTo: goButton.leadingAnchor, constant: -8),

            goButton.trailingAnchor.constraint(equalTo: newTabButton.leadingAnchor, constant: -4),
            goButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            goButton.widthAnchor.constraint(equalToConstant: 40),

            newTabButton.trailingAnchor.constraint(equalTo: closeTabButton.leadingAnchor, constant: -4),
            newTabButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            newTabButton.widthAnchor.constraint(equalToConstant: 28),

            closeTabButton.trailingAnchor.constraint(equalTo: incognitoButton.leadingAnchor, constant: -4),
            closeTabButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            closeTabButton.widthAnchor.constraint(equalToConstant: 28),

            incognitoButton.trailingAnchor.constraint(equalTo: settingsButton.leadingAnchor, constant: -4),
            incognitoButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            incognitoButton.widthAnchor.constraint(equalToConstant: 76),

            settingsButton.trailingAnchor.constraint(equalTo: toolbar.trailingAnchor),
            settingsButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            settingsButton.widthAnchor.constraint(equalToConstant: 82),

            tabBar.topAnchor.constraint(equalTo: toolbar.bottomAnchor, constant: 4),
            tabBar.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            tabBar.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            tabBar.heightAnchor.constraint(equalToConstant: 26),

            webViewContainer.topAnchor.constraint(equalTo: tabBar.bottomAnchor),
            webViewContainer.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            webViewContainer.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            webViewContainer.bottomAnchor.constraint(equalTo: statusBar.topAnchor),

            statusBar.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),
            statusBar.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            statusBar.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            statusBar.heightAnchor.constraint(equalToConstant: 18),
        ])
    }

    private func setupWebViewConfiguration() {
        sharedConfiguration = WKWebViewConfiguration()

        if isIncognito {
            sharedConfiguration.websiteDataStore = WKWebsiteDataStore.nonPersistent()
        }

        let userContentController = WKUserContentController()

        let ytScript = WKUserScript(source: youtubeAdSkipperScript, injectionTime: .atDocumentStart, forMainFrameOnly: false)
        userContentController.addUserScript(ytScript)

        if !isIncognito {
            for script in Settings.shared.loadExtensionScripts() {
                let userScript = WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: false)
                userContentController.addUserScript(userScript)
            }
        }

        sharedConfiguration.userContentController = userContentController

        compileAdBlockRules { [weak self] ruleList in
            DispatchQueue.main.async {
                if let ruleList = ruleList {
                    self?.adBlockRuleList = ruleList
                    self?.sharedConfiguration.userContentController.add(ruleList)
                }
                self?.createNewTab(url: Settings.shared.homePageURL)
            }
        }
    }

    private func createNewTab(url: String) {
        let tab = BrowserTab(configuration: sharedConfiguration)

        tab.onTitleChange = { [weak self] title in
            guard let self = self else { return }
            if let idx = self.tabs.firstIndex(where: { $0 === tab }) {
                self.tabBar.setLabel(title.isEmpty ? "New Tab" : title, forSegment: idx)
            }
        }
        tab.onURLChange = { [weak self] url in
            guard let self = self, self.tabs.firstIndex(where: { $0 === tab }) == self.currentTabIndex else { return }
            self.addressBar.stringValue = url
        }
        tab.onStatusMessage = { [weak self] msg in
            self?.statusBar.stringValue = msg
        }
        tab.onHistoryEntry = { [weak self] url, title in
            guard let self = self, !self.isIncognito else { return }
            self.appendHistory(url: url, title: title)
        }

        tabs.append(tab)
        let newIndex = tabs.count - 1

        tabBar.segmentCount = tabs.count
        tabBar.setLabel("New Tab", forSegment: newIndex)
        tabBar.selectedSegment = newIndex

        switchToTab(index: newIndex)
        tab.navigate(to: url)
    }

    private func switchToTab(index: Int) {
        guard index >= 0 && index < tabs.count else { return }

        for (i, tab) in tabs.enumerated() {
            if i == index {
                if tab.webView.superview == nil {
                    tab.webView.translatesAutoresizingMaskIntoConstraints = false
                    webViewContainer.addSubview(tab.webView)
                    NSLayoutConstraint.activate([
                        tab.webView.topAnchor.constraint(equalTo: webViewContainer.topAnchor),
                        tab.webView.bottomAnchor.constraint(equalTo: webViewContainer.bottomAnchor),
                        tab.webView.leadingAnchor.constraint(equalTo: webViewContainer.leadingAnchor),
                        tab.webView.trailingAnchor.constraint(equalTo: webViewContainer.trailingAnchor),
                    ])
                }
                tab.webView.isHidden = false
            } else {
                tab.webView.isHidden = true
            }
        }

        currentTabIndex = index
        tabBar.selectedSegment = index
        addressBar.stringValue = tabs[index].currentURL
        statusBar.stringValue = "Ready."
    }

    private func appendHistory(url: String, title: String) {
        let entry = "\(url)|\(title)\n"
        guard let data = entry.data(using: .utf8) else { return }
        let fileURL = Settings.shared.historyFileURL
        if let handle = try? FileHandle(forWritingTo: fileURL) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            try? data.write(to: fileURL)
        }
    }

    private func generateHistoryHTML() -> String {
        guard let content = try? String(contentsOf: Settings.shared.historyFileURL, encoding: .utf8) else {
            return "<html><head><title>History</title><style>body{font-family:-apple-system,Arial;background:#1e1e1e;color:#e0e0e0;padding:20px;}</style></head><body><h1>Browsing History</h1><p>No history yet.</p></body></html>"
        }
        var items = ""
        for line in content.split(separator: "\n", omittingEmptySubsequences: true) {
            let parts = line.split(separator: "|", maxSplits: 1)
            if parts.count == 2 {
                let url = String(parts[0])
                let title = String(parts[1])
                items += "<li><a href='\(url)'>\(title)</a><br><small style='color:#888'>\(url)</small></li>"
            }
        }
        return "<html><head><title>History</title><style>body{font-family:-apple-system,Arial;background:#1e1e1e;color:#e0e0e0;padding:20px;}a{color:#4da6ff;text-decoration:none;}a:hover{text-decoration:underline;}li{margin-bottom:10px;}</style></head><body><h1>Browsing History</h1><ul>\(items)</ul></body></html>"
    }
    
    private func generateAboutHTML() -> String {
            return "<html><head><title>About UBrowse</title><style>body{font-family:-apple-system,Tahoma,Geneva,Verdana,sans-serif;background:#1e1e1e;color:#fff;text-align:center;padding-top:50px;}h1{color:#4da6ff;font-size:48px;margin-bottom:5px;}.container{background:#2a2a2a;border-radius:10px;display:inline-block;padding:40px;box-shadow:0 4px 8px rgba(0,0,0,0.5);}p{color:#ccc;font-size:18px;}a{color:#70c5ce;}</style></head><body><div class='container'><h1>UBrowse Explorer</h1><p>Version 1.4</p><p>A lightweight, custom web browser built with Swift and WKWebView.</p><p>&copy; 2026 Streetisreal. All rights reserved.</p><p>Ported to macOS by bitetheapple.</div></body></html>"
        }

    @objc private func navigate() {
            guard currentTabIndex >= 0 && currentTabIndex < tabs.count else { return }
            var url = addressBar.stringValue.trimmingCharacters(in: .whitespaces)
            guard !url.isEmpty else { return }

            if url == "ubrowse://history" {
                tabs[currentTabIndex].webView.loadHTMLString(generateHistoryHTML(), baseURL: nil)
                return
            }
            if url == "ubrowse://about" {
                tabs[currentTabIndex].webView.loadHTMLString(generateAboutHTML(), baseURL: nil)
                return
            }

            var isSearch = false
            if url.contains(" ") {
                isSearch = true
            } else if !url.contains(".") && !url.contains("localhost") && !url.hasPrefix("ubrowse://") {
                isSearch = true
            }

            if isSearch {
                url = Settings.shared.searchURL(for: url)
                addressBar.stringValue = url
            }

            tabs[currentTabIndex].navigate(to: url)
            window?.makeFirstResponder(tabs[currentTabIndex].webView)
        }
    @objc private func goBack() {
        guard currentTabIndex >= 0 && currentTabIndex < tabs.count else { return }
        tabs[currentTabIndex].goBack()
    }

    @objc private func goForward() {
        guard currentTabIndex >= 0 && currentTabIndex < tabs.count else { return }
        tabs[currentTabIndex].goForward()
    }

    @objc private func newTab() {
        createNewTab(url: Settings.shared.homePageURL)
    }

    @objc private func closeTab() {
        guard currentTabIndex >= 0 && currentTabIndex < tabs.count else { return }
        tabs[currentTabIndex].webView.removeFromSuperview()
        tabs.remove(at: currentTabIndex)
        tabBar.segmentCount = tabs.count

        if tabs.isEmpty {
            NSApp.terminate(nil)
            return
        }

        for (i, tab) in tabs.enumerated() {
            tabBar.setLabel(tab.title, forSegment: i)
        }

        let newIndex = min(currentTabIndex, tabs.count - 1)
        currentTabIndex = -1
        switchToTab(index: newIndex)
    }

    @objc private func tabSelected() {
        switchToTab(index: tabBar.selectedSegment)
    }

    @objc private func openIncognitoWindow() {
        let controller = BrowserWindowController(incognito: true)
        BrowserWindowController.incognitoWindows.append(controller)
    }

    @objc private func openSettings() {
        if settingsWindowController == nil {
            settingsWindowController = SettingsWindowController()
            settingsWindowController?.onSettingsSaved = { [weak self] in
                self?.applyTheme()
                self?.settingsWindowController = nil
            }
        }
        settingsWindowController?.window.makeKeyAndOrderFront(nil)
    }

    private func triggerEasterEgg() {
        guard currentTabIndex >= 0 && currentTabIndex < tabs.count else { return }
        let easterURL = "https://www.streetisreal.com/easteregg/"
        addressBar.stringValue = easterURL
        tabs[currentTabIndex].navigate(to: easterURL)
        statusBar.stringValue = "Easter Egg Activated!"
    }

    @objc private func handleOpenNewTab(_ notification: Notification) {
        let url = notification.userInfo?["url"] as? String ?? Settings.shared.homePageURL
        createNewTab(url: url)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
