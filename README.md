# MyMoney

<p align="center">
  <strong>Cross-platform personal finance, wealth tracking, compliance-aware refund management &amp; market-watch suite built with Flutter and Supabase.</strong><br/>
  Deep Emerald (<code>#064635</code>) identity • 16 Built-in Themes + Liquid Glass • English (<code>en</code>), Hindi (<code>hi</code>) &amp; Marathi (<code>mr</code>) • Local-first SQLite + Optional Cloud Sync • Zero ads
</p>

<p align="center">
  <a href="https://pranavagrawalll.github.io/MyMoney/"><img src="https://img.shields.io/badge/Web%20App-Live%20PWA-064635?style=flat-square&logo=googlechrome&logoColor=white" alt="Web App"/></a>
  <a href="https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.0.0"><img src="https://img.shields.io/badge/Release-v1.0.0-10B981?style=flat-square&logo=github&logoColor=white" alt="Release v1.0.0"/></a>
  <img src="https://img.shields.io/badge/Android-APK-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Android"/>
  <img src="https://img.shields.io/badge/macOS-Desktop-000000?style=flat-square&logo=apple&logoColor=white" alt="macOS"/>
  <img src="https://img.shields.io/badge/Windows-x64%20%7C%20ARM64-0078D6?style=flat-square&logo=windows&logoColor=white" alt="Windows x64 and ARM64"/>
  <img src="https://img.shields.io/badge/iOS-Web%20App%20%2F%20PWA-555555?style=flat-square&logo=apple&logoColor=white" alt="iOS via PWA"/>
</p>

<p align="center">
  <a href="https://pranavagrawalll.github.io/MyMoney/">Live Web App</a> •
  <a href="https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.0.0">Download v1.0.0</a> •
  <a href="RELEASE_NOTES.md">Release Notes</a> •
  <a href="https://github.com/pranavagrawalll/MyMoney">GitHub Repository</a>
</p>

---

## Table of Contents

- [Overview](#overview)
- [Core Accounting Rules](#core-accounting-rules)
- [Complete Feature List](#complete-feature-list)
- [Tech Stack & Architecture](#tech-stack--architecture)
- [Security & Privacy](#security--privacy)
- [Installation & Downloads (`v1.0.0`)](#installation--downloads-v100)
- [Developer Setup & Build Commands](#developer-setup--build-commands)
- [CI/CD & Repository Layout](#cicd--repository-layout)
- [Disclaimer](#disclaimer)

---

## Overview

**MyMoney** (`mymoney`, `v1.0.0+1`) is a privacy-focused, local-first personal finance application built with Flutter and optional **Supabase** cloud synchronization. As of **January 2027**, it ships across **Android**, **macOS**, **Windows (`x64` & `ARM64`)**, **Web**, and **iOS (via Web App / PWA)** with full **English (`en`)**, **Hindi (`hi`)**, and **Marathi (`mr`)** localization.

Every user account is physically isolated in its own local SQLite database (`mymoney.db` / per-account `mymoney_<accountId>.db`, schema **v19**) with atomic repository-level transactions, account-scoped preferences, and optional cloud sync protected by strict PostgreSQL Row Level Security (RLS), circuit breakers, and automatic polling fallback.

---

## Core Accounting Rules

MyMoney enforces non-negotiable accounting invariants at the repository layer inside atomic SQLite transactions—UI widgets never mutate balances directly:

1. **Total Balance = Cash + Card + UPI only.** Investment holdings and market values are strictly separate and are **never** added to Total Balance.
2. **Investment BUY:** Reduces available money in the selected account (`Cash`, `Card`, or `UPI`) and counts as an investment expense in expense views. Never double-counted across ledgers and never counted as savings.
3. **Investment SELL:** Credits sale proceeds to the selected money account and reduces holding quantity (over-selling is blocked).
4. **Transfers:** Move funds between `Cash`, `Card`, and `UPI` without inflating income, expenses, or Total Balance.
5. **Emergency Transactions:** Deduct from the selected account, require a non-empty reason, and are strictly excluded from standard budget limits and usage calculations.
6. **Free Public Market Sources Only:** Market quotes, currency rates, and commodity benchmarks come strictly from free public sources—no paid APIs, no synthetic/estimated quotes, and no unsupported regional rates.

---

## Complete Feature List

### Dashboards, Navigation & Themes
- **Switchable Dashboard Layouts (`DashboardLayoutPreset`):** `Clean Bento`, `Portal Glass`, `Analytics Suite`, and `Split Summary`, plus **Overall vs. Monthly** scope switching on Home.
- **16 Built-in Themes + Liquid Glass:** `Airy Teal Light`, `Emerald Dark Glass`, `Coral Dark Glass`, `Cyber Dark Analytics`, `Mocha Dark Panel`, `Soft Warm Glass`, `Navy`, `Emerald Green` (`#064635`), `Midnight`, `Violet`, `Emerald Noir`, `Rose Latte`, `Crimson Dark`, `Copper Amber`, `Ocean Teal`, and `Obsidian Cyan`. Includes **Liquid Glass** translucent UI mode, Light / Dark / System mode, custom palette picker & saved presets, WCAG contrast helpers, font scaling, per-account theme scoping, and switchable sidebar styles (`collapsibleFlyOut` / `floatingPillAccordion`).
- **Launcher View & Quick Access (`LauncherViewScreen`):** Categorized launcher grid, one-tap **Saved Transaction Templates** (`TransactionTemplateService`), global search (`app_global_search.dart`), and **Global Hide Amount Toggle** (`AmountVisibilityService`) with clean uniform dot masking.
- **Localization (`en`, `hi`, `mr`):** Full UI and in-app User Manual translations generated via `flutter gen-l10n` (`lib/l10n/app_en.arb`, `app_hi.arb`, `app_mr.arb`) and switchable anytime via `LanguagePickerSheet`.

### Transactions, Virtualization, Trash & Calendar
- **Multi-Filter Ledger & Virtualization (`TransactionsScreen`):** High-performance `SliverList.builder` rendering across hundreds/thousands of entries, search & filters (type, payment method, account, category, date range, amount), bulk selection, split transactions (`SplitTransactionSheet` / `SplitRepository`), and transaction nicknames/timestamps/timezones.
- **6 Switchable Transaction Layouts (`TransactionViewLayout`):** `List`, `Carousel`, `Grid`, `Compact`, `Grouped` (groups related accounts like `Bank 1` / `Bank 2`), and `Stacked`.
- **Custom Categories (`CustomCategoryService`):** Create custom color-coded categories, hide defaults, and organize spending flexibly.
- **Calendar View (`CalendarScreen`):** Full-date activity background highlights, greyed past empty days, and date-indexed ledger review.
- **Trash & Undo Delete (`TrashService`, `TrashScreen`, `UndoDeleteToast`):** Soft-delete recovery with instant **Undo** snackbar, restoration, and permanent delete.

### Budgets, Savings Goals, Autopay & Smart Rules
- **Budgets & Savings Goals (`BudgetScreen`, `BudgetRepository`, `SavingsGoalRepository`):** Monthly overall and per-category caps with threshold notifications (`BudgetAlertService`) plus goal progress tracking.
- **Emergency Fund Ledger (`EmergencyScreen`):** Dedicated ledger requiring a non-empty reason per entry and isolated from standard budgets.
- **Autopay Reminders (`AutopayScreen`, `AutopayRepository`, `AutopayAlertService`):** Tracks recurring mandates, EMIs, and subscriptions with upcoming payment alerts and optional Supabase realtime sync.
- **Smart Category Rules (`SmartRulesScreen`, `SmartRulesEngine`, `CategoryRuleRepository`):** Auto-categorization rules with `contains`, `prefix`, and `regex` match modes (`RuleMatchType`) plus smart Indian merchant auto-categorization.

### Refunds, RBI Protection & Duplicate Charge Detection
- **Refund Tracker (`RefundTrackerScreen`, `RefundRepository`):** Tracks general and duplicate-charge refunds with switchable **Standard Mode** and **RBI Protection Mode** (`RBI/DPSS/2026-27/484`, effective Dec 24, 2026).
  - **`T + 1` calendar day deadlines:** UPI P2P (`upi_p2p`), IMPS (`imps`), Card-to-Card (`card_to_card`).
  - **`T + 5` calendar day deadlines:** UPI Merchant (`upi_merchant`), ATM Cash Withdrawal (`atm_cash`), Card PoS / E-commerce (`card_pos_ecom`).
  - **Automatic delay compensation:** Computes `₹100/day` for overdue days past the deadline (`withinDeadline`, `overdue`, `refundedOnTime`, `refundedLate`).
  - **Transparent interest comparison:** Expected Refund includes base refund + RBI delay compensation (no interest added); optional Simple and Daily Compound interest calculations are shown separately using public benchmark rates (`RefundInterestService`) or custom overrides.
- **Duplicate Charge Detection (`DuplicateDetectionService`, `transaction_deduplication_helper.dart`):** Automatically flags suspicious duplicate debits and links them to refund tracking.

### Investments, CAS Import, Live Market Watch & Technical Charts
- **Investment Portfolio (`InvestmentScreen`, `InvestmentRepository`):** Tracks Stocks, Mutual Funds, ETFs, Gold, Silver, and more—kept strictly separate from liquid **Total Balance**.
- **CAS PDF Import (`CasPdfParserService`, `CasRepository`, `cas_portfolio_section.dart`):** Imports Consolidated Account Statement (CAS) PDFs into portfolio holdings.
- **Live Market Watch (`MarketWatchScreen`, `investment_market_watch.dart`, `MarketPriceService`, `MarketProxyClient`):** Free public quotes via the `market-proxy` Edge Function, invested-asset live rates, customizable visibility toggles (`MarketGraphPreferences`), and verified physical copper / copper scrap benchmark sections (`CopperBenchmarkService`, `CopperScrapMarketService`).
- **Interactive Technical Charts (`lib/widgets/market_charts/`, `lib/widgets/charts/`, `technical_indicators.dart`):** Zoomable price history charts with 7 indicators:
  - **Overlays:** `SMA 20`, `EMA 9`, `EMA 20`, `Bollinger Bands (20, 2)`, `VWAP`
  - **Oscillators:** `RSI (14)`, `MACD (12, 26, 9)`

### Imports, OCR Bill Scan, GSTIN & CA Report Export
- **Bank Statement Import (`BankStatementParserService`, `StatementAnalysisService`, `statement_import_flow.dart`):** High-recall multi-page **PDF** (`syncfusion_flutter_pdf`), **Excel** (`excel`), and **CSV** import with desktop drag-and-drop (`statement_drop_zone_dialog.dart`), animated progress dialog, and pre-import review.
- **PDF / OCR Bill Scanning (`BillScanService`, `web_pdf_ocr_bridge.dart`, `web/pdf_ocr_helper.js`, `bill_widgets.dart`):** Camera/image/PDF receipt scanning and duplicate-bill content hashing (`bill_content_hash`) to prefill transactions and avoid duplicates.
- **Android SMS / Notification Auto-Detect (`AndroidTxDetectorService`, `NotificationTransactionParser`, `TxDetectorSettingsScreen`):** Strictly **Android-only** (`!kIsWeb && Platform.isAndroid`) local SMS and notification transaction detection with confirmation dialogs.
- **GSTIN Validator & GST Awareness (`lib/features/gst/gstin_validator.dart`, `GstAwarenessScreen`):** Format and checksum validation for Indian GSTINs alongside educational GST awareness tools.
- **Data & CA Report Export (`ExportDataScreen`, `DataExportService`, `CaStatementReportExporter`):** Exports standard reports and detailed Chartered Accountant (CA)-grade statements with reconciliation checks, operating splits, category summaries, and disclaimer sign-off in **PDF**, **Excel (`.xlsx`)**, **CSV**, **JSON Backup**, and **TXT**.

### AI Assistant, Suggestions, News, Offers, Coins & Utilities
- **AI Finance Assistant (`FinanceAssistantScreen`, `FinanceAssistantService`):** Conversational assistant powered by the `ai-finance-assistant` Edge Function.
- **Smart Suggestions, What-If Simulator & Allocation Planner (`SuggestionsScreen`, `lib/features/suggestions/`):** Personalized saving recommendations, interactive percentage-cutback What-If Simulator, `SmartAllocationPlannerCard`, asset education profiles, and explainer video block (`video_player`).
- **Finance News & Scam Alerts (`lib/features/news/`):** Toggleable headlines via `news-proxy` prioritizing fresh scam, fraud, phishing, and cyber-crime alerts alongside everyday finance stories.
- **Smart Calculator & Multi-Currency FX (`SmartCalculatorScreen`, `SmartCalculatorEngine`, `CurrencyExchangeService`, `MultiCurrencyLedger`):** Built-in financial calculator and multi-currency conversion ledger.
- **MyMoney Coins (`CoinsRepository`):** Local SQLite reward/savings coins ledger.
- **Card & Student Offers (`lib/features/offers/`):** Verified student offers with step-by-step *How to Avail* instructions & official links, plus AI-assisted card offer lookups via `card-offers-assistant` (without hardcoded bank preset clutter).

### Lending, Safekeeping, Household Splits & Member Linking
- **Lending & Borrowing (`LendingScreen`, `LendingRepository`, `LendingAlertService`):** Embedded IOU ledger (`lent` / `borrowed`), interest modes (`none` / `simple` / `compound`), partial repayments, liquid balance sync, optional member linking, and Loan EMI Calculator.
- **Safekeeping (`SafekeepingScreen`, `SafekeepingRepository`):** Tracks money held with/for others (`given` / `taken`) with liquid balance sync, **Mark Returned**, and **Undo**.
- **Individuals (`IndividualsScreen`):** Unified per-person net balance aggregated across Lending, Safekeeping, and Household entries.
- **Household Shared Budgets, Splits & QR Invites (`HouseholdScreen`, `HouseholdSyncService`, `GroupSplittingService`, `AccountQrDialog`, `MemberLookupInviteField`, `MemberLinkService`):** Shared household expenses, group split invite requests, unique QR payloads, typo-tolerant fuzzy member search, accept/reject notifications, and **Notification Center** (`NotificationCenterSheet`, `AppNotificationService`) with unread badge, tap-to-navigate, and delete.

### Guidance, Sync, Widgets & Desktop Integrations
- **Spotlight Guided Tutorials & User Manual (`page_tutorial_overlay.dart`, `TutorialPreferences`, `UserManualScreen`):** Permission-first 4-band spotlight overlays across main tabs and Analysis/Market sub-tabs (*enabled by default on native; disabled by default on Web* and toggleable/resettable anytime under **More → Tutorials**), plus a searchable 6-chapter localized User Manual.
- **Cloud Sync, Realtime & Update Checker (`lib/features/sync/`, `AppRemoteConfig`, `AppUpdateService`):** Optional cross-device sync backed by Supabase Auth, PostgreSQL RLS, `CircuitBreaker` polling fallback, live remote feature config, and GitHub Releases update checking.
- **Home-Screen Widgets (`WidgetSyncService`, `WidgetSettingsScreen`):**
  - **Android (`AppWidgetProvider`):** Quick Balance & Quick-Add, Monthly Summary, Live Market Rates, Recent Transactions.
  - **macOS (`MyMoneyWidgets` WidgetKit):** Native SwiftUI widget extension.
  - **iOS (`MyMoneyWidgets` WidgetKit):** Source included in `ios/MyMoneyWidgets/` for Xcode builds.
- **Desktop Menu Bar & System Tray:** `MacOsMenuBarService` (macOS menu bar status item) and `WindowsTrayService` (Windows system tray menu) with live liquid balance and quick-action deep links (`mymoney://add?type=expense|income|transfer`, `mymoney://markets`, `mymoney://analytics`, `mymoney://calculator`).

---

## Tech Stack & Architecture

| Layer | Technologies & Versions (from `pubspec.yaml`) |
| :--- | :--- |
| **Framework & SDK** | Flutter (`material_ui: ^1.1.0`, `flutter_localizations`, `cupertino_icons: ^1.0.8`), **Dart SDK `^3.14.0`** |
| **State Management** | Built-in Flutter `ChangeNotifier` / reactive controllers & services (zero heavy third-party state boilerplate) |
| **Local Database** | SQLite **`mymoney.db`** (per-account isolated file, **schema version `19`**, **22 core tables** in `lib/database/app_database.dart`) via `sqflite: ^2.4.6`, `sqflite_common_ffi: ^2.4.7`, `sqflite_common_ffi_web: ^1.3.2` (`sqlite3.wasm` + `sqflite_sw.js`) |
| **Preferences & Secure Storage** | `flutter_secure_storage: ^11.2.0`, `shared_preferences: ^2.5.6`, `path: ^1.9.1`, `path_provider: ^2.1.7` |
| **Backend & Cloud Sync** | `supabase_flutter: ^2.18.4` — Auth, PostgreSQL with strict RLS, Realtime publications, and Edge Functions |
| **Auth, Security & Media** | `local_auth: ^3.0.4`, `crypto: ^3.0.8`, `qr_flutter: ^4.1.0`, `video_player: ^2.14.1` |
| **Documents & Parsing** | `syncfusion_flutter_pdf: ^33.2.13`, `pdf: ^3.12.0`, `excel: ^4.0.6`, `file_picker: ^13.6.3`, `image_picker: ^1.2.4` |
| **Desktop, Widgets & Comms** | `home_widget: ^0.11.0`, `tray_manager: ^0.9.2`, `window_manager: ^0.7.2`, `flutter_local_notifications: ^23.0.4`, `http: ^1.6.0`, `url_launcher: ^6.3.1` |
| **L10n & Linting** | `l10n.yaml` (`app_en.arb` template → `AppLocalizations`), `flutter_lints: ^6.0.0` |

### Supabase Backend (Public Capabilities)
- **PostgreSQL + RLS & Realtime:** Public migrations cover `phone_verifications`, `app_feedback`, `user_profile_settings`, `market_usage_events`, cloud-sync RLS hardening, `household_groups` & `household_expenses`, `autopay_mandates` realtime publication, `group_invite_requests`, and `member_link_notifications`.
- **Public Edge Functions (`supabase/functions/`):**
  - `ai-finance-assistant` — Conversational finance guidance
  - `card-offers-assistant` — Card offers lookup helper
  - `market-proxy` — Free public market, FX, benchmark, and reference-rate proxy
  - `news-proxy` — Finance news & scam alert feed proxy
  - `notify-feedback` — In-app user feedback forwarding
  - `whatsapp-reverse-otp` — Optional reverse WhatsApp OTP verification flow

### High-Level Folder Tree

```text
MyMoney/
├── lib/
│   ├── core/motion/             # Motion tokens, page transitions, scroll reveals
│   ├── database/                # app_database.dart (schema v19, 22 tables) & dedup helper
│   ├── features/                # account, assistant, auth, config, feedback, gst,
│   │                            # news, offers, security, suggestions, sync
│   ├── l10n/                    # app_en.arb, app_hi.arb, app_mr.arb + generated l10n
│   ├── models/                  # 16 domain models (transactions, refunds, CAS, IOUs, etc.)
│   ├── repositories/            # 14 atomic SQLite repositories
│   ├── screens/                 # 29 screens (Overview, Transactions, Analysis, Launcher, etc.)
│   ├── services/                # 48 platform, parser, market, export, tray & sync services
│   ├── theme/                   # 16 built-in themes, Liquid Glass & WCAG contrast helpers
│   ├── utils/                   # Currency formatter, fuzzy search, time & selection utils
│   ├── widgets/                 # Dashboard layouts, 6 tx layouts, charts, tutorials, nav bar
│   └── main.dart                # App entry point & navigation shell
├── supabase/
│   ├── config.toml              # Local Supabase CLI config
│   ├── functions/               # Public Edge Functions (AI, offers, market, news, feedback, OTP)
│   └── migrations/              # PostgreSQL schema, RLS & realtime migrations
├── test/                        # 81 unit & widget test files
├── android/                     # Android runner, 4 AppWidgetProviders, SMS/notification listeners
├── ios/                         # iOS runner & MyMoneyWidgets WidgetKit source
├── macos/                       # macOS runner & MyMoneyWidgets WidgetKit extension
├── windows/                     # Windows desktop runner & CMake build config
├── web/                         # PWA manifest, index.html, sqlite3.wasm, sqflite_sw.js, PDF OCR JS
└── .github/workflows/           # deploy-web.yml, build-windows.yml, release-and-deploy.yml
```

---

## Security & Privacy

- **Password Hashing (`PasswordHasher`):** PBKDF2-HMAC-SHA256 (`60,000` default iterations) with a fresh 16-byte CSPRNG salt per account, 32-byte derived key, and constant-time comparison—plain-text passwords are never stored.
- **Account-Scoped SQLite Isolation (`AccountStorageService`):** Each user account stores its own isolated SQLite database (`mymoney_<accountId>.db`), preferences, attachments, and cache under `<root>/accounts/<accountId>/`.
- **Secure Session Storage (`SecureSessionStorage`):** Cloud auth tokens are stored via `flutter_secure_storage` rather than plain preferences.
- **App Lock, Biometrics, PIN & Passkey (`AppLockService`, `WebPasskeyBridge`):** Supports device biometrics, separate alphanumeric/PIN app password lock (hashed locally), WebAuthn passkeys on Web, **TOTP 2FA** (`TotpSetupDialog` + QR), **Phone Linking** (`PhoneLinkDialog`), and **Reverse WhatsApp OTP** (`ReverseWhatsAppOtpService`). Also includes localized Email OTP Spam/Junk reminders.
- **Input & File Validation (`InputSanitizer`, `ImportFileSecurityGuard`):** Blocks script/HTML/SQLi payloads, disallowed extensions, double extensions, and spoofed executable headers before import.
- **Strict Supabase RLS & Privacy-Safe Telemetry:** Cloud tables enforce Row Level Security scoped to the authenticated user/household. Market usage telemetry (`MarketUsageTelemetry`) batches only anonymized `item_key` / `item_type` / `action` tuples—never balances, transactions, or personal identifiers.

---

## Installation & Downloads (`v1.0.0`)

Visit the [**GitHub Releases (`v1.0.0`)**](https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.0.0) page to download the package for your platform:

### Android
1. Download **`MyMoney-Android-release.apk`**.
2. Open the APK on your device and allow **Install unknown apps** for your browser/file manager if prompted.
3. Optional: enable home-screen widgets and Android-only SMS/notification auto-detect from inside the app.

### macOS
1. Download **`MyMoney-macOS-release.zip`** and extract it.
2. Drag **`mymoney.app`** into `/Applications`.
3. **First open (Gatekeeper):** Because the build is distributed outside the Mac App Store, macOS may show a Gatekeeper warning. **Right-click** `mymoney.app` → **Open** → confirm **Open** (or allow it under *System Settings → Privacy & Security*).

### Windows (`x64` & `ARM64`)
1. Download the build matching your PC:
   - **`MyMoney-Windows-x64-release.zip`** — standard 64-bit Intel/AMD Windows PCs.
   - **`MyMoney-Windows-arm64-release.zip`** — Windows on ARM devices.
   - *(Note: 32-bit `x86` Windows is not supported by Flutter.)*
2. **Extract the entire `.zip` archive** to a folder (do not run from inside the zip preview).
3. Launch **`mymoney.exe`**. Required VC++ runtime DLLs are bundled when needed.

### Web & iOS (PWA)
- Open the live Web App on any modern browser: **[https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/)**
- **On iPhone / iPad (iOS):** Open the live link in **Safari** → tap the **Share** button → select **Add to Home Screen** to install MyMoney as a standalone Web App (PWA).

---

## Developer Setup & Build Commands

```bash
# 1. Clone the repository & fetch packages
git clone https://github.com/pranavagrawalll/MyMoney.git
cd MyMoney
flutter pub get

# 2. Generate localizations (after editing lib/l10n/*.arb)
flutter gen-l10n

# 3. Static analysis & full test suite
flutter analyze
flutter test

# 4. Run locally
flutter run
```

### Release Builds (with optional `--dart-define` placeholders)

Copy `.env.example` as a reference for available build-time variables. Never commit real credentials or private keys.

```bash
# Android APK
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your_publishable_anon_key \
  --dart-define=OTP_WEBHOOK_URL=your_otp_webhook_url \
  --dart-define=WHATSAPP_BUSINESS_NUMBER=your_whatsapp_business_number

# macOS Release
flutter build macos --release \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your_publishable_anon_key \
  --dart-define=OTP_WEBHOOK_URL=your_otp_webhook_url \
  --dart-define=WHATSAPP_BUSINESS_NUMBER=your_whatsapp_business_number

# Windows Release (run on Windows x64 or ARM64)
flutter build windows --release \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your_publishable_anon_key \
  --dart-define=OTP_WEBHOOK_URL=your_otp_webhook_url \
  --dart-define=WHATSAPP_BUSINESS_NUMBER=your_whatsapp_business_number

# Web (GitHub Pages base href)
flutter build web --release --base-href "/MyMoney/" \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your_publishable_anon_key \
  --dart-define=OTP_WEBHOOK_URL=your_otp_webhook_url \
  --dart-define=WHATSAPP_BUSINESS_NUMBER=your_whatsapp_business_number
```

---

## CI/CD & Repository Layout

Three GitHub Actions workflows under `.github/workflows/` automate builds and public web deployment:

- **`deploy-web.yml`** — Builds Flutter Web (`--base-href "/MyMoney/"`) and deploys the public PWA to **GitHub Pages** on pushes to `main` or manual dispatch.
- **`build-windows.yml`** — Matrix build for **Windows `x64`** (`windows-latest`) and **Windows `ARM64`** (`windows-11-arm`), bundles architecture-matching VC++ runtime DLLs, uploads artifacts, and can attach both release zips to a GitHub Release tag on manual dispatch.
- **`release-and-deploy.yml`** — Runs `flutter analyze`, builds & packages `MyMoney-Windows-x64-release.zip` (attaching to GitHub Releases on tags/releases), and builds/deploys the public web app to GitHub Pages.

> Local-only files, `.env` / `.env.*` (except `.env.example`), backups, build artifacts, and temporary CLI directories are excluded via `.gitignore`.

---

## Disclaimer

MyMoney is a personal finance tracking, budgeting, and educational tool. Market quotes, technical indicators, commodity benchmarks, interest estimates, GSTIN checks, AI assistant responses, CA-style report exports, and RBI delay-compensation calculations (including `RBI/DPSS/2026-27/484` deadline and `₹100/day` estimates) are provided strictly for **informational purposes** and do **not** constitute financial, investment, tax, or legal advice. Always verify balances, bank statements, regulatory deadlines, and investment decisions with your bank, official circulars, or a qualified Chartered Accountant / advisor.
