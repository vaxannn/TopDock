# TopDock

<p align="center">
  <img src="Resources/AppIcon.png" width="128" height="128" alt="TopDock Icon" />
</p>

<p align="center">
  <strong>A lightweight, native Liquid Glass dropdown dock for macOS right beneath your Menu Bar.</strong>
</p>

<p align="center">
  <a href="https://github.com/vaxannn/TopDock/releases/latest">
    <img src="https://img.shields.io/github/v/release/vaxannn/TopDock?style=for-the-badge&label=Download%20DMG&color=2ea44f" alt="Download Latest Release" />
  </a>
  <img src="https://img.shields.io/badge/macOS-13.0%2B-000000?style=for-the-badge&logo=apple&logoColor=white" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/Apple-Notarized-2ea44f?style=for-the-badge&logo=apple&logoColor=white" alt="Apple Notarized" />
  <img src="https://img.shields.io/badge/Swift-6-F05138?style=for-the-badge&logo=swift&logoColor=white" alt="Swift 6" />
</p>

---

## Features

- **Menu Bar & Global Hotkey:** Lives cleanly in the macOS Menu Bar without cluttering the Dock. Left-click or press `⌥ + Space` to toggle the floating dock from anywhere; right-click for quick actions (Show/Hide, Settings, Quit).
- **Liquid Glass Floating Dock:** Built with native macOS vibrancy (`NSVisualEffectView`), specular highlights, and selectable glass presets (*Dark Glass*, *Liquid Glass*, *Ultra Thin*, *Deep Blur*).
- **Flexible Grid & Sizing:** Customize dock width (`Compact`, `Medium`, `Wide`, or custom slider up to 1400px), icon size (`36px – 84px`), and items per row (`3 – 16`) with multi-row wrapping and drag-and-drop reordering.
- **Instant App Search & Pinning:** Type any application name directly inside the dock to launch or pin it immediately, or drop apps straight from Finder.
- **Active App Indicators & Auto-Squircle Masking:** Subtle glowing indicators show running apps, and square icons are automatically masked to the standard macOS squircle shape.
- **Bilingual Interface (`EN` / `HY`):** Launches in English by default with instant one-click switching between English (`EN`) and Armenian (`HY`) in Settings.
- **Ultra-Lightweight:** Native Swift 6 & SwiftUI + AppKit architecture using **0.0% idle CPU** and **< 55 MB RAM**, with native `SMAppService` Launch at Login support.

---

## Download & Install

1. Download **`TopDock.dmg`** (or **`TopDock-1.2.2.dmg`**) from the [**Latest Release**](https://github.com/vaxannn/TopDock/releases/latest).
2. Open the `.dmg`, drag **TopDock** into **Applications**, and launch — signed with Apple Developer ID and notarized by Apple for instant Gatekeeper approval.

---

## Requirements

- macOS 13.0 (Ventura) or newer
- Apple Silicon or Intel Mac

---

## Build from Source

```bash
# Build and install to /Applications
./build_app.sh

# Launch TopDock
open /Applications/TopDock.app
```

To package a drag-and-drop `.dmg` installer (requires `create-dmg`):

```bash
./scripts/build_dmg.sh 1.2.2
```
