//
//  BrowserWindowController.swift
//  UBrowse
//
//  Created by dylan on 6/6/26.
//

import Cocoa
import WebKit

class BrowserWindowController: NSWindowController {

    private var addressBar: NSTextField!
    private var goButton: NSButton!
    private var backButton: NSButton!
    private var forwardButton: NSButton!
    private var newTabButton: NSButton!
    private var closeTabButton: NSButton!
    private var settingsButton: NSButton!
    private var tabBar: NSSegmentedControl!
    private var statusBar: NSTextField!
    private var webViewContainer: NSView!

    private var tabs: [BrowserTab] = []
    private var currentTabIndex: Int = -1
    private var adBlockRuleList: WKContentRuleList?
    private var settingsWindowController: SettingsWindowController?
    private var sharedConfiguration: WKWebViewConfiguration!

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1200, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "UBrowse Explorer 1.2"
        window.center()
        self.init(window: window)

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
    }

    private func applyTheme() {
        if Settings.shared.isDarkMode {
            window?.appearance = NSAppearance(named: .darkAqua)
        } else {
            window?.appearance = NSAppearance(named: .aqua)
        }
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

            closeTabButton.trailingAnchor.constraint(equalTo: settingsButton.leadingAnchor, constant: -4),
            closeTabButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            closeTabButton.widthAnchor.constraint(equalToConstant: 28),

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
        let userContentController = WKUserContentController()

        let ytScript = WKUserScript(source: youtubeAdSkipperScript, injectionTime: .atDocumentStart, forMainFrameOnly: false)
        userContentController.addUserScript(ytScript)

        for script in Settings.shared.loadExtensionScripts() {
            let userScript = WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: false)
            userContentController.addUserScript(userScript)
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

    @objc private func navigate() {
        guard currentTabIndex >= 0 && currentTabIndex < tabs.count else { return }
        let url = addressBar.stringValue.trimmingCharacters(in: .whitespaces)
        guard !url.isEmpty else { return }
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

    @objc private func openSettings() {
        if settingsWindowController == nil {
            settingsWindowController = SettingsWindowController()
            settingsWindowController?.onSettingsSaved = { [weak self] in
                self?.applyTheme()
                self?.settingsWindowController = nil
            }
        }
        settingsWindowController?.showWindow(nil)
        settingsWindowController?.window?.makeKeyAndOrderFront(nil)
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
