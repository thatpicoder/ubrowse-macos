//
//  AppDelegate.swift
//  UBrowse
//
//  Created by dylan on 6/6/26.
//

import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {

    var windowController: BrowserWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        windowController = BrowserWindowController()
        windowController?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
