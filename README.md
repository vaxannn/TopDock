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

## 🚀 Build & Release Pipeline (Ինչպես հավաքել և թողարկել)

### 1. Տեղային Release Build և Տեղադրում
```bash
# Հավաքել և տեղադրել /Applications-ում
./build_app.sh

# Գործարկել
open /Applications/TopDock.app
```

### 2. Drag-and-Drop .DMG Ինստալյատորի Ստեղծում (`create-dmg`)
```bash
# Ստեղծել Fancy Drag-and-Drop DMG և SHA256 չեքսամ
./scripts/build_dmg.sh 1.2.0

# Ստեղծված DMG-ն գտնվում է dist/ պանակում՝
open dist/TopDock.dmg
```

### 3. Ավտոմատ GitHub Actions Release (Tag Push-ով)
Նախագծում տեղադրված է ավտոմատացված CI/CD workflow (`.github/workflows/release.yml`)։
Նոր տարբերակ (Release) հրապարակելու համար պարզապես տվեք tag և push արեք GitHub․

```bash
# Ստեղծել նոր release tag (օրինակ՝ v1.2.0)
git tag v1.2.0

# Ուղարկել GitHub
git push origin v1.2.0
```
GitHub Actions-ն ավտոմատ․
1. Կհավաքի Swift նախագիծը macOS runner-ում (Apple Silicon / Universal)։
2. Կստորագրի `.app`-ը Hardened Runtime-ով։
3. `create-dmg`-ով կպատրաստի Drag-and-Drop `.dmg` ինստալյատորը դեպի `/Applications`։
4. Կհաշվարկի SHA256 չեքսամը։
5. Կստեղծի GitHub Release և կկցի `TopDock-1.2.0.dmg`, `TopDock.dmg` և `.sha256` ֆայլերը։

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
