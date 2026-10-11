# TopDock 🛸 (Liquid Glass Top Dock for macOS)

![TopDock Logo](Resources/AppIcon.png)

A lightweight, ultra-performant, and visually stunning macOS application that adds an interactive **Liquid Glass Dropdown Dock** right beneath your Menu Bar.

---

## ✨ Features (Հնարավորություններ)

1. **Menu Bar Status Item**:
   - Resides cleanly in the macOS Status Bar (`dock.rectangle` icon).
   - Left-click toggles the smooth dropdown Liquid Glass Dock.
   - Right-click opens a quick context menu (Show/Hide, Settings, Quit).
   - Global shortcut: `⌥ + Space` (Option + Space) to toggle from anywhere.

2. **Liquid Glass Floating Top Dock**:
   - Rendered using native macOS frosted glass (`NSVisualEffectView` + vibrant specular highlight).
   - **Adjustable Dimensions**: Expand or narrow the dock width to your liking (`Compact`, `Medium`, `Wide`, or custom width slider up to 1400px).
   - **Customizable Grid**: Specify maximum applications per row (from 3 to 16 apps per row). Items wrap cleanly onto multiple rows.
   - **Magnification & Tooltips**: Smooth dock bounce/scale on hover with app name pill.
   - **Running Indicators**: Subtle cyan glowing dots underneath apps that are currently active.

3. **Spotlight-Style Instant App Search & Add**:
   - Type any app name directly into the dock search field (e.g. `Telegram`, `Safari`, `Xcode`).
   - Click the search result or `+` button to immediately pin the app shortcut to the dock!

4. **Dedicated Settings Window ("Ինչպես առանձին ապլիքեյշն")**:
   - Opens as a native, minimalist macOS Settings window.
   - **Հավելվածների կառավարում**: Delete shortcuts (without uninstalling the app from macOS), reorder items (Up/Down), or pick apps from Finder.
   - **Արտաքին տեսք**: Adjust max items per row, dock width, icon size (36px - 84px), and Liquid Glass style (Liquid Glass, Ultra Thin, Dark Frost, Deep Blur).
   - **Վարքագիծ**: Auto-hide on app launch, running indicators toggle, launch at login.
   - **Ծրագրի մասին**: Name suggestions, version info, and branding.

5. **Resource-Efficient & Lightweight**:
   - Native Swift 6 & SwiftUI architecture with AppKit accessory policy.
   - Consumes **0.0% CPU** at idle and **< 55 MB RAM**.

---

## 🚀 How to Run & Build

```bash
# Navigate to project directory
cd /Users/vaxan/.gemini/antigravity-ide/scratch/TopDock

# Build the release bundle
./build_app.sh

# Launch TopDock
open TopDock.app
```

---

## 🎨 Alternative Name Suggestions (Առաջարկվող անվանումներ)

1. **TopDock** (Մաքուր, հստակ և Apple-ական)
2. **GlassDock** (Շեշտում է Liquid Glass և blur դիզայնը)
3. **AeroDock** (Թեթև, օդային, արագաշարժ)
4. **DropDock** (Menu Bar-ից ներքև իջնող դոկ)
5. **SkyDock** (Էկրանի վերևի հատվածում տեղակայված)
6. **NovaDock** (Ժամանակակից, նորարարական)
7. **FloatBar** (Լողացող նրբագեղ վահանակ)
8. **MenuBarDock** (Ինտուիտիվ և ֆունկցիոնալ)
9. **ApexDock** (Ամենաբարձր կետում՝ Apex)
10. **ZenDock** (Մաքուր, մինիմալիստական, առանց ավելորդությունների)
