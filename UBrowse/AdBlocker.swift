//
//  AdBlocker.swift
//  UBrowse
//
//  Created by dylan on 6/6/26.
//

import WebKit

let blockedDomains: [String] = [
    "doubleclick.net",
    "googleadservices.com",
    "googlesyndication.com",
    "amazon-adsystem.com",
    "taboola.com",
    "outbrain.com"
]

let adBlockRules: String = {
    let rules = blockedDomains.map { domain in
        """
        {
            "trigger": {
                "url-filter": "\(NSRegularExpression.escapedPattern(for: domain).replacingOccurrences(of: "\\.", with: "\\\\."))"
            },
            "action": { "type": "block" }
        }
        """
    }
    return "[\(rules.joined(separator: ","))]"
}()

let youtubeAdSkipperScript = """
(function() {
    const style = document.createElement('style');
    style.innerHTML = `
        ytd-ad-slot-renderer,
        ytd-companion-slot-renderer,
        ytd-player-legacy-desktop-watch-ads-renderer,
        ytd-promoted-sparkles-web-renderer,
        .ytd-video-masthead-ad-v3-renderer,
        .ytp-ad-image-overlay,
        div#root.style-scope.ytd-display-ad-renderer,
        div.ad-container { display: none !important; }
    `;
    document.head.appendChild(style);
    setInterval(() => {
        const skipBtn = document.querySelector('.ytp-ad-skip-button, .ytp-ad-skip-button-modern, .ytp-skip-ad-button');
        if (skipBtn) { skipBtn.click(); }
        const isAdPlaying = document.querySelector('.ad-showing, .ytp-ad-player-overlay');
        if (isAdPlaying) {
            const video = document.querySelector('video');
            if (video && !isNaN(video.duration)) {
                video.playbackRate = 16.0;
                video.currentTime = video.duration - 0.1;
            }
        }
        const adOverlay = document.querySelector('.ytp-ad-overlay-close-button');
        if (adOverlay) { adOverlay.click(); }
    }, 50);
})();
"""

func compileAdBlockRules(completion: @escaping (WKContentRuleList?) -> Void) {
    WKContentRuleListStore.default().compileContentRuleList(
        forIdentifier: "UBrowseAdBlock",
        encodedContentRuleList: adBlockRules
    ) { list, error in
        if let error = error {
            print("AdBlock rule compile error: \(error)")
        }
        completion(list)
    }
}
