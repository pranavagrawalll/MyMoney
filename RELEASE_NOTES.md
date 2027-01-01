# MyMoney `v1.0.0` — Release Notes

**Release Date:** January 1, 2027  
**App Version:** `1.0.0+1`  
**Live Public Web App:** [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/)  
**GitHub Release:** [https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.0.0](https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.0.0)  
**Platforms:** Android • macOS • Windows (`x64` & `ARM64`) • Web & iOS (PWA)  
**Languages:** English (`en`) • Hindi (`hi` — हिन्दी) • Marathi (`mr` — मराठी)

---

## What's New & Improved in `v1.0.0`

**MyMoney `v1.0.0`** brings together the complete local-first personal finance suite (`mymoney.db` SQLite schema **v19**, 22 tables) with optional Supabase cloud sync hardened with Row Level Security (RLS):

- **Core Accounting Integrity:** Enforces `Total Balance = Cash + Card + UPI` strictly separate from Investment holdings, atomic BUY/SELL handling (no double-counting, over-selling blocked), neutral Transfers, and Emergency Transactions isolated from standard budgets.
- **16 Built-in Themes, Liquid Glass & Switchable Layouts:** Expanded theme catalog with global **Liquid Glass** translucent UI styling, per-account theme preset scoping, 4 Home dashboard layouts (`Clean Bento`, `Portal Glass`, `Analytics Suite`, `Split Summary`), **Overall vs. Monthly** Home scope switcher, and **Launcher View** with one-tap transaction templates.
- **Transactions Performance & 6 Account Layouts:** Virtualized `SliverList.builder` ledger rendering, 6 switchable transaction views (`List`, `Carousel`, `Grid`, `Compact`, `Grouped`, `Stacked`), custom color-coded categories, **Calendar** full-date activity highlights with greyed past empty days, transaction nicknames/timestamps, duplicate-charge detection, and soft-delete **Undo** / **Trash**.
- **Analysis Workspace, Refunds & RBI Protection (`RBI/DPSS/2026-27/484`):** Unified workspace embedding Analytics, Budgets, Emergency, Autopay, Lending & Borrowing (with liquid balance sync, optional member linking & EMI calculator), Safekeeping, Individuals, and **Refunds** with `T + 1` / `T + 5` deadlines, `₹100/day` overdue compensation estimates, and separate optional simple/compound interest comparisons.
- **Investments, CAS Import & Live Market Watch:** Live public quotes via `market-proxy` (free public sources only), invested-asset live rates, customizable Market Watch & comparison graph toggles, physical copper & copper scrap benchmarks, 7 technical indicators (`SMA 20`, `EMA 9`, `EMA 20`, `Bollinger Bands`, `VWAP`, `RSI 14`, `MACD`), and **CAS PDF** import.
- **Upgraded Statement Import, OCR & CA Report Export:** Improved multi-page PDF/Excel/CSV bank statement recall and animated import progress, desktop drag-and-drop, OCR bill scanning with duplicate `bill_content_hash` detection, **GSTIN** format/checksum validator & GST awareness, and detailed **CA Report** exports (PDF, Excel `.xlsx`, CSV, JSON, TXT) with reconciliation checks, operating splits, and disclaimer sign-off.
- **AI Assistant, News/Scam Alerts, Offers & Utilities:** Conversational AI Finance Assistant, Smart Suggestions & What-If Simulator, Smart Allocation Planner, Finance News prioritizing fresh scam/cyber-crime alerts, expanded **Student Offers** with *How to Avail* steps & official links, Card Offers lookup (cleaned of hardcoded bank preset chips), Smart Calculator, Multi-Currency FX, and MyMoney Coins.
- **Member Lookup, Notification Center & Live Updates:** Optional member lookup/linking for Lending, Safekeeping, and Household splits with accept/reject alerts, **Notification Center** bell (unread badge, click-to-navigate, delete), **Analysis Export** picker, expanded widget customization, GitHub Releases update checker, and server-driven remote feature flags.
- **Security, Passkey & Tutorials:** PBKDF2-HMAC-SHA256 password hashing (`60,000` iterations, random 16-byte salt), account-scoped SQLite isolation, `FlutterSecureStorage`, mandatory/first-time App Password/PIN prompt, biometrics & WebAuthn passkey sign-in, TOTP 2FA, Phone Linking, reverse WhatsApp OTP, `InputSanitizer`, `ImportFileSecurityGuard`, and permission-first Spotlight Guided Tutorials (*on by default on native; off by default on Web*) plus a 6-chapter localized User Manual.
- **Cross-Platform Widgets & Desktop Trays:** Android home-screen widgets (4 providers) and Android-only SMS/notification auto-detect, macOS `MyMoneyWidgets` WidgetKit & Menu-Bar quick-access item, Windows System Tray menu, and `mymoney://` deep links.

---

## Release Assets (`v1.0.0`)

| Platform | Asset | Notes |
| :--- | :--- | :--- |
| **Android** | `MyMoney-Android-release.apk` | Direct APK install (includes 4 home-screen widgets & Android-only SMS/notification auto-detect) |
| **macOS** | `MyMoney-macOS-release.zip` | macOS release bundle (includes `MyMoneyWidgets` & Menu-Bar status item) |
| **Windows (64-bit)** | `MyMoney-Windows-x64-release.zip` | For standard 64-bit Intel/AMD Windows PCs (VC++ runtime DLLs bundled if needed) |
| **Windows (ARM64)** | `MyMoney-Windows-arm64-release.zip` | For Windows on ARM devices (VC++ runtime DLLs bundled if needed) |
| **Web & iOS** | [Live PWA](https://pranavagrawalll.github.io/MyMoney/) | Runs directly in the browser; on iOS Safari, tap **Share → Add to Home Screen** |

---

## Install Notes

- **Android:** Download `MyMoney-Android-release.apk` and open it to install. Allow **Install unknown apps** for your browser or file manager if prompted.
- **macOS:** Download and extract `MyMoney-macOS-release.zip`, drag `mymoney.app` into `/Applications`. On first launch, if Gatekeeper warns about an unidentified developer, **right-click `mymoney.app` → Open → Open** (or allow it in *System Settings → Privacy & Security*).
- **Windows:** Download the zip matching your architecture (`x64` or `arm64`), **extract the full archive** to a folder, and run `mymoney.exe`. Do not launch directly from inside the zip viewer.
- **Web & iOS:** Open [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/) directly. On iPhone/iPad, open in **Safari** and choose **Share → Add to Home Screen**.

---

## Known Limitations & Notes

- **iOS Distribution:** Currently distributed via the **Web App / PWA** rather than a native App Store IPA.
- **Android-Only SMS/Notification Auto-Detect:** Due to platform OS restrictions, automatic SMS and notification transaction detection is available **only on Android** and safely disabled on macOS, Windows, Web, and iOS.
- **32-bit Windows Unsupported:** Windows releases cover **64-bit (`x64`)** and **ARM64 (`arm64`)** only (Flutter does not support 32-bit `x86` Windows).
- **Free Public Market APIs:** Market quotes, FX rates, benchmarks, and reference interest rates rely exclusively on free public sources; availability or refresh cadence may vary depending on upstream public endpoints.
- **Web Tutorials Default Off:** Spotlight guided tutorials start **disabled on Web** so first-time browser users are not interrupted by overlays; toggle them ON anytime under **More → Tutorials**.
- **Informational Disclaimer:** Market data, technical indicators, GSTIN checks, AI assistant responses, CA report exports, and RBI delay-compensation estimates (`RBI/DPSS/2026-27/484`) are for **informational purposes only** and do not constitute financial, investment, tax, or legal advice.
