//
//  Settings.swift
//  UBrowse
//
//  Created by dylan on 6/6/26.
//

import Foundation

enum SearchEngine: Int {
    case google = 0
    case bing = 1
    case duckDuckGo = 2

    var baseURL: String {
        switch self {
        case .google: return "https://www.google.com/search?q="
        case .bing: return "https://www.bing.com/search?q="
        case .duckDuckGo: return "https://duckduckgo.com/?q="
        }
    }

    var displayName: String {
        switch self {
        case .google: return "Google"
        case .bing: return "Bing"
        case .duckDuckGo: return "DuckDuckGo"
        }
    }
}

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
    var searchEngine: SearchEngine = .google

    private init() { load() }

    func load() {
            guard let data = try? String(contentsOf: configURL, encoding: .utf8) else { return }
            let parts = data.split(separator: "\n", omittingEmptySubsequences: false)
            if parts.count >= 1 { isDarkMode = parts[0] == "1" }
            if parts.count >= 2 { extensionsEnabled = parts[1] == "1" }
            if parts.count >= 3 { searchEngine = SearchEngine(rawValue: Int(parts[2]) ?? 0) ?? .google }
            if parts.count >= 4 { homePageURL = String(parts[3]) }
        }

    func save() {
            let content = "\(isDarkMode ? 1 : 0)\n\(extensionsEnabled ? 1 : 0)\n\(searchEngine.rawValue)\n\(homePageURL)"
            try? content.write(to: configURL, atomically: true, encoding: .utf8)
        }
    
    var bookmarksFileURL: URL {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            return appSupport.appendingPathComponent("UBrowse/bookmarks.txt")
        }

        func loadBookmarks() -> [(name: String, url: String)] {
            guard let content = try? String(contentsOf: bookmarksFileURL, encoding: .utf8) else { return [] }
            var result: [(String, String)] = []
            for line in content.split(separator: "\n", omittingEmptySubsequences: true) {
                let parts = line.split(separator: "|", maxSplits: 1)
                if parts.count == 2 {
                    result.append((String(parts[0]), String(parts[1])))
                }
            }
            return result
        }

        func searchURL(for query: String) -> String {
            let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
            return searchEngine.baseURL + encoded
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
