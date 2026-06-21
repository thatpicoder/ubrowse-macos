//
//  SettingsWindowController.swift
//  UBrowse
//
//  Created by dylan on 6/6/26.
//

import Cocoa

class SettingsWindowController: NSObject {

    var window: NSWindow!
    private var darkModeCheckbox: NSButton!
    private var extensionsCheckbox: NSButton!
    private var homePageField: NSTextField!
    private var extensionsList: NSTableView!
    private var extensionsScrollView: NSScrollView!
    private var extensionNames: [String] = []
    private var searchEnginePopup: NSPopUpButton!

    var onSettingsSaved: (() -> Void)?

    override init() {
        super.init()
        let w = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 340),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        w.title = "Browser Settings"
        w.isReleasedWhenClosed = false
        w.center()
        self.window = w
        buildUI()
    }

    private func buildUI() {
        guard let contentView = window?.contentView else { return }

        darkModeCheckbox = NSButton(checkboxWithTitle: "Enable Dark Mode", target: nil, action: nil)
        darkModeCheckbox.state = Settings.shared.isDarkMode ? .on : .off
        darkModeCheckbox.frame = NSRect(x: 20, y: 305, width: 310, height: 22)
        contentView.addSubview(darkModeCheckbox)

        extensionsCheckbox = NSButton(checkboxWithTitle: "Enable Extensions (.js files)", target: nil, action: nil)
        extensionsCheckbox.state = Settings.shared.extensionsEnabled ? .on : .off
        extensionsCheckbox.frame = NSRect(x: 20, y: 275, width: 310, height: 22)
        contentView.addSubview(extensionsCheckbox)
        
        let searchLabel = NSTextField(labelWithString: "Preferred Search:")
                searchLabel.frame = NSRect(x: 20, y: 248, width: 140, height: 18)
                contentView.addSubview(searchLabel)

                searchEnginePopup = NSPopUpButton(frame: NSRect(x: 160, y: 244, width: 150, height: 25))
                searchEnginePopup.addItems(withTitles: [SearchEngine.google.displayName, SearchEngine.bing.displayName, SearchEngine.duckDuckGo.displayName])
                searchEnginePopup.selectItem(at: Settings.shared.searchEngine.rawValue)
                contentView.addSubview(searchEnginePopup)

        let homeLabel = NSTextField(labelWithString: "Default Home / New Tab URL:")
        homeLabel.frame = NSRect(x: 20, y: 220, width: 310, height: 18)
        contentView.addSubview(homeLabel)

        homePageField = NSTextField(string: Settings.shared.homePageURL)
        homePageField.frame = NSRect(x: 20, y: 193, width: 310, height: 22)
        contentView.addSubview(homePageField)

        let extLabel = NSTextField(labelWithString: "Detected Active Extensions:")
        extLabel.frame = NSRect(x: 20, y: 170, width: 310, height: 18)
        contentView.addSubview(extLabel)

        extensionsList = NSTableView()
        let col = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("ext"))
        col.title = "Extension"
        col.width = 290
        extensionsList.addTableColumn(col)
        extensionsList.headerView = nil
        extensionsList.dataSource = self
        extensionsList.delegate = self

        extensionsScrollView = NSScrollView(frame: NSRect(x: 20, y: 70, width: 310, height: 90))
        extensionsScrollView.documentView = extensionsList
        extensionsScrollView.hasVerticalScroller = true
        extensionsScrollView.borderType = .bezelBorder
        contentView.addSubview(extensionsScrollView)

        let saveButton = NSButton(title: "Save & Apply", target: self, action: #selector(saveSettings))
        saveButton.frame = NSRect(x: 115, y: 20, width: 120, height: 32)
        saveButton.bezelStyle = .rounded
        contentView.addSubview(saveButton)

        loadExtensionList()
    }

    private func loadExtensionList() {
        extensionNames = []
        if Settings.shared.uBlockDirectory != nil {
            extensionNames.append("[Core System] uBlock Origin Active")
        }
        extensionNames.append(contentsOf: Settings.shared.extensionFileNames())
        if extensionNames.isEmpty {
            extensionNames = ["(No extensions found)"]
        }
        extensionsList.reloadData()
    }

    @objc private func saveSettings() {
        Settings.shared.isDarkMode = darkModeCheckbox.state == .on
        Settings.shared.extensionsEnabled = extensionsCheckbox.state == .on
        Settings.shared.homePageURL = homePageField.stringValue
        Settings.shared.save()
        Settings.shared.searchEngine = SearchEngine(rawValue: searchEnginePopup.indexOfSelectedItem) ?? .google
        onSettingsSaved?()
        let alert = NSAlert()
        alert.messageText = "Settings Saved"
        alert.informativeText = "Settings saved successfully! Restart the browser to apply extension toggles."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.beginSheetModal(for: window!) { _ in self.window.orderOut(nil) }
    }
}

extension SettingsWindowController: NSTableViewDataSource, NSTableViewDelegate {
    func numberOfRows(in tableView: NSTableView) -> Int { extensionNames.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cell = NSTextField(labelWithString: extensionNames[row])
        cell.font = .systemFont(ofSize: 12)
        return cell
    }
}
