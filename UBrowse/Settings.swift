//
//  Settings.swift
//  UBrowse
//
//  Created by dylan on 6/6/26.
//

import Foundation

class Settings {
    static let shared = Settings()

    private let configURL: URL = {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("UBrowse")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("config.conf")
    }()

    var isDarkMode: Bool = true
    var extensionsEnabled: Bool = true
    var homePageURL: String = "https://www.streetisreal.com/ubrowse-landing-page/"

    private init() { load() }

    func load() {
        guard let data = try? String(contentsOf: configURL, encoding: .utf8) else { return }
        let parts = data.split(separator: "\n", omittingEmptySubsequences: false)
        if parts.count >= 1 { isDarkMode = parts[0] == "1" }
        if parts.count >= 2 { extensionsEnabled = parts[1] == "1" }
        if parts.count >= 3 { homePageURL = String(parts[2]) }
    }

    func save() {
        let content = "\(isDarkMode ? 1 : 0)\n\(extensionsEnabled ? 1 : 0)\n\(homePageURL)"
        try? content.write(to: configURL, atomically: true, encoding: .utf8)
    }

    var extensionsDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("UBrowse/extensions")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    var historyFileURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("UBrowse/history.txt")
    }

    var uBlockDirectory: URL? {
        let appDir = Bundle.main.bundleURL.deletingLastPathComponent()
        let ublock = appDir.appendingPathComponent("ublock")
        return FileManager.default.fileExists(atPath: ublock.path) ? ublock : nil
    }

    func loadExtensionScripts() -> [String] {
        guard extensionsEnabled else { return [] }
        let dir = extensionsDirectory
        guard let entries = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }
        return entries
            .filter { $0.pathExtension == "js" }
            .compactMap { try? String(contentsOf: $0, encoding: .utf8) }
    }

    func extensionFileNames() -> [String] {
        let dir = extensionsDirectory
        guard let entries = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }
        return entries.filter { $0.pathExtension == "js" }.map { $0.lastPathComponent }
    }
}
