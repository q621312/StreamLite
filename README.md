# StreamLite

A lightweight iOS 15+ WebKit-based live-streaming browser.

## First milestone

- Native UIKit application with one persistent WKWebView.
- iOS 15.0 deployment target.
- Persistent website data store (cookies and website data are retained).
- Inline media playback enabled; playback remains in WebKit.
- Foreground-only keep-screen-awake preference, enabled by default.
- No background refresh, hidden web views, preloading, or custom media extraction.

## Build

GitHub Actions generates an Xcode project with XcodeGen, builds for generic iOS devices without code signing, and packages the app as an IPA for TrollStore testing.

This is an initial engineering scaffold. Installation, media compatibility, fullscreen behavior, and long-duration thermal/power behavior still require real-device validation.

## Scope

StreamLite uses Apple's WKWebView/WebKit. It does not bundle Gecko or Chromium and does not promise universal support for MSE, DASH, or WebRTC. HLS and H.264 are the first media validation targets.
