# MyMoney

<p align="center">
  <strong>Cross-platform personal finance, wealth tracking, compliance-aware refund management &amp; market-watch suite built with Flutter and Supabase.</strong><br/>
  Deep Emerald (<code>#064635</code>) identity • English (<code>en</code>), Hindi (<code>hi</code>) &amp; Marathi (<code>mr</code>) • Local-first SQLite + Optional Cloud Sync • Zero ads &amp; zero bloat
</p>

<p align="center">
  <a href="https://pranavagrawalll.github.io/MyMoney/">Live Web App</a> •
  <a href="https://github.com/pranavagrawalll/MyMoney">GitHub Repository</a> •
  <a href="https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.0.0">Download v1.0.0</a> •
  <a href="RELEASE_NOTES.md">Full Release Notes</a>
</p>

---

## Table of Contents

- [Overview & Supported Platforms](#overview--supported-platforms)
- [Non-Negotiable Accounting Rules](#non-negotiable-accounting-rules)
- [Complete Feature Guide](#complete-feature-guide)
  - [1. Deep Emerald Theme & Switchable Dashboard Layouts](#1-deep-emerald-theme--switchable-dashboard-layouts)
  - [2. Home / Overview & Global Search](#2-home--overview--global-search)
  - [3. Transactions, Calendar, Trash & Undo](#3-transactions-calendar-trash--undo)
  - [4. Unified Analysis Workspace & Embedded Sub-Features](#4-unified-analysis-workspace--embedded-sub-features)
  - [5. Refunds & RBI Protection Mode (`RBI/DPSS/2026-27/484`)](#5-refunds--rbi-protection-mode-rbidpss2026-27484)
  - [6. Budgets, Emergency Fund, Autopay & Smart Rules](#6-budgets-emergency-fund-autopay--smart-rules)
  - [7. Suggestions, What-If Simulator, Coins Ledger & Smart Allocation](#7-suggestions-what-if-simulator-coins-ledger--smart-allocation)
  - [8. Finance News, AI Assistant, Offers & Utility Tools](#8-finance-news-ai-assistant-offers--utility-tools)
  - [9. Investments, Market Watch, Technical Charts & Benchmarks](#9-investments-market-watch-technical-charts--benchmarks)
  - [10. Imports, OCR Bill Scanning, GSTIN Check & Data Export](#10-imports-ocr-bill-scanning-gstin-check--data-export)
  - [11. Household Groups & Supabase Cloud Sync](#11-household-groups--supabase-cloud-sync)
  - [12. Spotlight Guided Tutorials & In-App User Manual](#12-spotlight-guided-tutorials--in-app-user-manual)
  - [13. Security, Authentication & App Lock](#13-security-authentication--app-lock)
- [Platform Integrations, Widgets & Deep Links](#platform-integrations-widgets--deep-links)
- [Localization (`en`, `hi`, `mr`)](#localization-en-hi-mr)
- [Tech Stack](#tech-stack)
- [Repository Folder Layout](#repository-folder-layout)
- [Local Development, Testing & Release Builds](#local-development-testing--release-builds)
- [CI/CD Release & GitHub Pages Workflow](#cicd-release--github-pages-workflow)
- [Disclaimer](#disclaimer)

---

## Overview & Supported Platforms

**MyMoney** is a privacy-focused, local-first personal finance suite built with Flutter (`mymoney`, `v1.0.0+1`, Dart SDK `^3.14.0`). All user accounts remain strictly isolated in local SQLite (`mymoney.db`) with account-scoped preferences and optional **Supabase** cloud sync hardened with Row Level Security (RLS), circuit breakers, and automatic polling fallback if realtime drops.

| Platform | Target / Architecture | Shell & Integration Highlights |
| :--- | :--- | :--- |
| **Android** | Universal APK | Mobile bottom navigation with always-visible word-wise wrapping labels, 4 `AppWidgetProvider` home-screen widgets, and Android-only SMS/notification auto-detect. |
| **iOS** | `arm64` (unsigned release zip) | Mobile bottom navigation, SwiftUI `WidgetKit` extension (`MyMoneyWidgets`), biometric/local auth, and `mymoney://` deep links. |
| **macOS** | Universal / `arm64` | Desktop shell with sidebar navigation, `MyMoneyWidgets` WidgetKit extension, and Menu-Bar quick-access status item (`MacOsMenuBarService`). |
| **Windows** | `x64` (`windows-latest` CI build) | Desktop shell with `window_manager`, System Tray quick-access menu (`WindowsTrayService`), and packaged VC++ runtime DLLs. |
| **Web** | Browser (CanvasKit + WASM SQLite) | `sqflite_common_ffi_web` (`sqlite3.wasm`, `sqflite_sw.js`), responsive desktop/mobile layout, live at [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/). |

> **Repository:** [https://github.com/pranavagrawalll/MyMoney](https://github.com/pranavagrawalll/MyMoney)  
> **Live Public Web App:** [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/)

---

## Non-Negotiable Accounting Rules

MyMoney enforces strict accounting invariants at the repository layer inside atomic SQLite transactions—UI widgets never mutate balances directly:

1. **Total Balance = Cash + Card + UPI only.** Investment holdings and market values are strictly separate and are **never** added to Total Balance.
2. **Investment BUY:** Reduces available money in the selected account (`Cash`, `Card`, or `UPI`) and counts as an investment expense in expense views (never double-counted across ledgers and never counted as savings).
3. **Investment SELL:** Credits sale proceeds to the selected money account and reduces holding quantity (over-selling is blocked).
4. **Transfers:** Move money between `Cash`, `Card`, and `UPI` without inflating income, expenses, or Total Balance.
5. **Emergency Transactions:** Deduct from the selected account, require a non-empty reason, and are strictly excluded from standard budget limits and usage calculations.

---

## Complete Feature Guide

### 1. Deep Emerald Theme & Switchable Dashboard Layouts

- **Visual Identity:** Signature **Deep Emerald (`#064635`)** accent palette (`lib/theme/app_theme.dart`) with WCAG contrast helpers (`contrastRatio`, `bestOnColor`, `bestOnSurfaces`, `ensureContrastOnSurfaces`) that preserve legibility across light, dark, and custom user-picked themes.
- **Custom Theme Controls:** Light/dark mode toggle, custom accent color picker (`ColorPickerDialog`), and per-account theme persistence.
- **Switchable Dashboard Layouts (`DashboardLayoutPreset` in `lib/screens/overview_screen.dart` & `lib/widgets/dashboard_layouts/`):**
  - `Clean Bento` (`CleanBentoDashboardLayout`) — default card-based overview
  - `Portal Glass` (`PortalGlassDashboardLayout`) — translucent glassmorphic presentation
  - `Analytics Suite` (`AnalyticsSuiteDashboardLayout`) — chart-forward analytical home screen
  - `Split Summary` (`SplitSummaryDashboardLayout`) — balanced two-column/split snapshot

### 2. Home / Overview & Global Search

- Displays liquid **Total Balance** (`Cash + Card + UPI`) alongside individual account cards managed via `AccountsManagerSheet`.
- Quick actions for adding **Expense**, **Income**, **Transfer**, **Emergency** transactions, and importing bank statements.
- Monthly budget utilization, savings goal progress (`SavingsGoalRepository`), and recent activity list.
- Global search overlay (`lib/widgets/app_global_search.dart`) for jumping straight to transactions, screens, and tools.
- Responsive navigation shell: mobile bottom navigation bar (`lib/widgets/bottom_nav_bar.dart`) with always-visible labels wrapped word-wise (`maxLines: 2`), plus desktop sidebar navigation.

### 3. Transactions, Calendar, Trash & Undo

- **Transactions Screen (`lib/screens/transactions_screen.dart`):** Multi-filter search across transaction type, payment method (`Cash` / `Card` / `UPI`), account, category, date range, and amount. Supports bulk selection, split transactions (`SplitTransactionSheet` / `SplitRepository`), and rich transaction tiles.
- **Calendar View (`lib/screens/calendar_screen.dart`):** Date-indexed daily spending/income overview integrated with the transaction ledger.
- **Duplicate Charge Detection (`DuplicateDetectionService` & `transaction_deduplication_helper.dart`):** Flags suspicious duplicate debits and links them into duplicate-refund tracking.
- **Undo & Trash Recovery (`TrashService` / `TrashScreen` / `UndoDeleteToast`):** Soft-deletion with instant snackbar **Undo** and full restoration or permanent deletion from **Trash**.

### 4. Unified Analysis Workspace & Embedded Sub-Features

All secondary financial trackers stay **embedded directly inside the Analysis workspace** (`lib/screens/analysis_screen.dart`) inside the main app shell—preserving navigation context without jarring full-screen detours:

- **Analytics:** Monthly and overall savings, invested principal (kept separate from liquid balance), commitments snapshot, income vs. expense ratio bars, account & category breakdowns, and interactive charts (`lib/widgets/financial_analysis_charts.dart`, `lib/widgets/charts/`).
- **Budgets (`lib/screens/budget_screen.dart`):** Overall monthly spending cap and per-category limits with threshold alerts (`BudgetAlertService`).
- **Emergency (`lib/screens/emergency_screen.dart`):** Dedicated emergency fund ledger requiring a non-empty reason per entry and excluded from standard budgets.
- **Refunds (`lib/screens/refund_tracker_screen.dart`):** General and duplicate-charge refund tracker with switchable **Standard Mode** and **RBI Protection Mode** (detailed below).
- **Autopay (`lib/screens/autopay_screen.dart`):** Recurring mandates, EMIs, and subscriptions with upcoming payment alerts (`AutopayAlertService`) and optional Supabase realtime updates (`enable_realtime_autopay_mandates` migration).
- **Lending & Borrowing (`lib/screens/lending_screen.dart`):** Embedded IOU ledger supporting `lent` and `borrowed` directions, `none` / `simple` / `compound` interest options, partial repayments, reminders (`LendingAlertService`), and a built-in Loan EMI Calculator.
- **Safekeeping (`lib/screens/safekeeping_screen.dart`):** Embedded ledger for money held with or for others (`given` / `taken`) with **Mark Returned** and **Undo**.
- **Individuals (`lib/screens/individuals_screen.dart`):** Unified per-person net balance aggregated across Lending, Safekeeping, and Household entries.

### 5. Refunds & RBI Protection Mode (`RBI/DPSS/2026-27/484`)

MyMoney provides switchable **`RefundTrackingMode`** (**Standard** vs. **RBI Protection Mode**, managed by `RefundModePreferences`) modeled on the **RBI Digital Payments – Customer Protection Directions, 2026 (`RBI/DPSS/2026-27/484`, effective Dec 24, 2026)**:

- **Settlement Deadlines (`RbiTransactionType` in `lib/models/refund_record.dart`):**
  - **`T + 1` calendar day:** `UPI P2P Transfer` (`upi_p2p`), `IMPS Transfer` (`imps`), `Card-to-Card Transfer` (`card_to_card`).
  - **`T + 5` calendar days:** `UPI Merchant Payment` (`upi_merchant`), `ATM Cash Withdrawal` (`atm_cash`), `Card PoS / E-commerce` (`card_pos_ecom`).
- **Lifecycle Statuses (`RbiRefundStatus`):** `withinDeadline`, `overdue`, `refundedOnTime`, and `refundedLate`.
- **Automatic Delay Compensation:** Computes **`₹100/day`** (`rbiDailyCompensationInr = 100.0`) for each overdue day past the `T + 1` or `T + 5` deadline via `rbiEstimatedCompensation()`.
- **Expected Refund (Without Interest):** `effectiveExpectedRefund()` / `finalExpectedAmount()` computes the base expected refund plus applicable RBI compensation (**no interest added** to the official Expected Refund total).
- **Optional Interest Breakdown (Opportunity Cost Comparison):**
  - **Est. Interest (Simple):** `estimatedInterest()` calculates simple interest on the **original blocked amount** over the days held.
  - **Compound Interest (Daily):** `compoundInterestOnIncreasingDailyAmount()` calculates compound interest on the **increasing daily balance** so users can compare opportunity cost transparently without distorting Expected Refund totals.
- **Reference Rate Fetching (`RefundInterestService`):** Fetches public India reference rates through `market-proxy` (RBI policy benchmark → World Bank → SBI savings rate fallback) and allows custom user override rates (`0%–50% p.a.`), defaulting to an editable indicative `6.00% p.a.` benchmark when offline.

### 6. Budgets, Emergency Fund, Autopay & Smart Rules

- **Budgets:** Global and per-category caps backed by `BudgetRepository` and `BudgetAlertService`.
- **Emergency Fund Separation:** Strictly isolated from budget calculations and clearly tagged across lists and analytics.
- **Autopay Mandates:** Tracks recurring bills, EMIs, and subscriptions with due-date alerting via `AutopayRepository` and `AutopayAlertService`.
- **Smart Rules Engine (`lib/screens/smart_rules_screen.dart` & `lib/services/smart_rules_engine.dart`):** User-defined auto-categorization rules backed by `CategoryRuleRepository` supporting three match modes (`RuleMatchType`): `contains`, `prefix`, and `regex`.

### 7. Suggestions, What-If Simulator, Coins Ledger & Smart Allocation

- **Personalized Suggestions (`lib/screens/suggestions_screen.dart` & `lib/features/suggestions/`):** Actionable expense-saving insights (`FinancePersonalizedSuggestion`, `FinanceSuggestionSnapshot`) generated from spending patterns.
- **What-If Simulator:** Interactive percentage cutback simulator projecting potential monthly and annual savings.
- **Smart Allocation Planner (`SmartAllocationPlannerCard` / `SmartAllocationPlan`):** Helps split surplus funds thoughtfully across goals and categories.
- **Asset Education Profiles (`AssetEducationProfile`):** Educational growth context with risk disclosures.
- **Coins Ledger (`CoinsRepository`):** Tracks reward/savings coins and milestones inside the local SQLite database.

### 8. Finance News, AI Assistant, Offers & Utility Tools

- **Finance News (`lib/features/news/`):** Toggleable (`FinanceNewsPreferences`) personal finance and market headlines fetched via the `news-proxy` Supabase Edge Function (`FinanceNewsService`).
- **AI Finance Assistant (`lib/screens/finance_assistant_screen.dart` & `lib/features/assistant/`):** Conversational finance helper routed through the `ai-finance-assistant` Edge Function.
- **Card & Student Offers (`lib/features/offers/`):** Curated student offers (`student_offers_data.dart`) and AI-assisted card offer lookup (`card-offers-assistant` Edge Function).
- **Smart Calculator & Multi-Currency FX (`lib/screens/smart_calculator_screen.dart`, `SmartCalculatorEngine`, `CurrencyExchangeService`, `MultiCurrencyLedger`):** Built-in financial calculator and multi-currency conversion support.
- **Feedback Submission (`lib/screens/feedback_screen.dart` & `notify-feedback` Edge Function)** and **Terms & Conditions (`lib/screens/terms_and_conditions_screen.dart`)**.

### 9. Investments, Market Watch, Technical Charts & Benchmarks

- **Investment Portfolio (`lib/screens/investment_screen.dart` & `InvestmentRepository`):** Tracks holdings across Gold, Silver, Stocks, Mutual Funds, ETFs, and CAS PDF imports. Strictly separated from liquid **Total Balance**.
- **Market Watch (`lib/screens/market_watch_screen.dart` & `lib/widgets/investment_market_watch.dart`):** Live quotes for equities, commodities, and currencies fetched exclusively from free public sources via `MarketPriceService` and `MarketProxyClient` (`market-proxy` Edge Function)—no paid APIs and no synthetic/estimated quotes.
- **Commodity & Scrap Benchmarks:** Dedicated sections for physical copper benchmarks (`CopperBenchmarkService`, `physical_copper_benchmark_section.dart`) and copper scrap market data (`CopperScrapMarketService`, `copper_scrap_market_section.dart`) backed only by verified live sources.
- **Interactive Analytical Graphs (`lib/widgets/market_charts/`, `MarketGraphPreferences`, `InvestmentHistoricalPriceService`):** Zoomable price history charts with 7 technical indicators (`TechnicalIndicator` in `lib/services/technical_indicators.dart`):
  - **Overlays:** `SMA 20`, `EMA 9`, `EMA 20`, `Bollinger Bands (20, 2)`, `VWAP`
  - **Oscillators:** `RSI (14)`, `MACD (12, 26, 9)`

### 10. Imports, OCR Bill Scanning, GSTIN Check & Data Export

- **Bank Statement Import (`BankStatementParserService`, `StatementAnalysisService`, `statement_import_flow.dart`, `statement_drop_zone_dialog.dart`):** Parses **PDF** (`syncfusion_flutter_pdf`) and **Excel** (`excel`) statements with drag-and-drop desktop support and pre-import analysis review.
- **CAS PDF Import (`CasPdfParserService`, `CasRepository`, `cas_portfolio_section.dart`):** Imports Consolidated Account Statement (CAS) PDFs into the investment portfolio.
- **OCR Bill / Receipt Scanning (`BillScanService`, `bill_widgets.dart`):** Captures or picks receipt images (`image_picker` / `file_picker`) to prefill transaction details.
- **GSTIN Validation & GST Tools (`lib/features/gst/gstin_validator.dart`, `lib/screens/gst_awareness_screen.dart`):** Validates Indian GSTIN format and checksums alongside GST awareness utilities.
- **Data Export (`lib/screens/export_data_screen.dart`, `DataExportService`):** Exports financial records for personal backup and reporting (including PDF generation via `pdf`).

### 11. Household Groups & Supabase Cloud Sync

- **Household Groups (`lib/screens/household_screen.dart`, `HouseholdSyncService`, `20261224000000_household_groups.sql`):** Shared expense tracking and net balances with household members.
- **Supabase Cloud Sync (`lib/features/sync/`):** Optional cloud synchronization across devices backed by Supabase Auth & PostgreSQL (`SupabaseAuthBridge`, `CloudSyncService`, `CloudSyncStatusPill`).
- **Hardened Reliability (`CircuitBreaker`):** Protects sync calls with circuit breakers and automatic polling fallback if realtime connections drop, backed by RLS hardening migrations (`20261223000000_cloud_sync_rls_hardening.sql`).
- **Remote Config & Telemetry (`AppRemoteConfig`, `MarketUsageTelemetry`):** Feature flags and anonymized market usage analytics.

### 12. Spotlight Guided Tutorials & In-App User Manual

- **Permission-First Guided Tutorials (`lib/widgets/page_tutorial_overlay.dart`, `TutorialPreferences`, `PermissionOnboardingService`):**
  - Tutorials **never** precede or overlap an active OS permission prompt.
  - Uses 4 non-overlapping scrim bands around spotlight cutouts so the highlighted control stays crisp and re-dims smoothly when tapping **Next**.
  - Enabled by default on main tabs and embedded sub-tabs (*Budgets*, *Emergency*, *Refunds*, *Autopay*, *Lending & Borrowing*, *Safekeeping*, *Individuals*, *Market Watch*, *Analytical Graphs*).
  - **Skip** disables the tutorial **only** for that specific `pageKey`—all other pages keep their guides active.
  - Globally toggleable or **Reset all** anytime under **More → Tutorials** (also synced via `tutorials_enabled` / `tutorials_dismissed_pages`).
- **Searchable In-App User Manual (`lib/screens/user_manual_screen.dart` under `More`):**
  - Comprehensive 6-chapter guide covering Navigation, Balance Separation, Refunds & RBI Rules, Investments & Suggestions, Tutorials & Permissions, and Security/Sync/Troubleshooting.
  - Features live search filtering, category chips, Expand/Collapse All, and localized `en` / `hi` / `mr` content.

### 13. Security, Authentication & App Lock

- **Local Account Isolation (`AccountStorageService`, `SecureSessionStorage`, `flutter_secure_storage`):** Each account gets its own isolated SQLite data and account-scoped preferences.
- **App Lock (`AppLockService`, `AppLockScreen`, `local_auth`):** Supports biometric and passcode app lock protection.
- **Authentication & Verification (`lib/features/auth/`):**
  - Password hashing (`PasswordHasher`), sign-in/sign-up (`WelcomeAuthScreen`), password change (`ChangePasswordScreen`), and reset flows (`ResetPasswordScreen`).
  - **TOTP 2FA Setup (`TotpSetupDialog`)** with QR code support (`qr_flutter`).
  - **Phone Linking (`PhoneLinkDialog`)** backed by Supabase `phone_verifications` migrations.
  - **Reverse WhatsApp OTP (`ReverseWhatsAppOtpService`, `ReverseWhatsAppVerificationDialog`, `whatsapp-reverse-otp` Edge Function):** Optional public WhatsApp Business verification flow.
  - **Email OTP Spam / Junk Notice (`OtpDeliveryService`):** Localized (`en`, `hi`, `mr`) reminder instructing users to check their **Spam / Junk** folder before requesting a resend.

---

## Platform Integrations, Widgets & Deep Links

### Android Home-Screen Widgets (`AppWidgetProvider` + `home_widget`)
Implemented under `android/app/src/main/kotlin/com/example/mymoney/` with XML layouts in `android/app/src/main/res/layout/`:
- **Quick Balance & Quick-Add** (`QuickBalanceWidgetProvider.kt` / `widget_quick_balance.xml`)
- **Monthly Summary** (`MonthlySummaryWidgetProvider.kt` / `widget_monthly_summary.xml`)
- **Live Market Rates** (`MarketRatesWidgetProvider.kt` / `widget_market_rates.xml`)
- **Recent Transactions** (`RecentTransactionsWidgetProvider.kt` / `widget_recent_transactions.xml`)

### iOS & macOS WidgetKit (`MyMoneyWidgets`)
- **iOS:** `ios/MyMoneyWidgets/MyMoneyWidgets.swift` (`MyMoneyWidgetsExtension.xcscheme`, entitlements & colorset). Note: the `v1.0.0` iOS zip is unsigned—sign via Xcode to attach `MyMoneyWidgets`.
- **macOS:** `macos/MyMoneyWidgets/MyMoneyWidgets.swift` plus Menu-Bar status item (`lib/services/macos_menubar_service.dart` using `tray_manager` & `window_manager`).

### Windows System Tray
- Implemented in `lib/services/windows_tray_service.dart` (strictly guarded with `!kIsWeb && Platform.isWindows`).
- Displays live liquid balance (`Cash + Card + UPI`) and quick actions for Expense, Income, Transfer, Live Markets, Analytics, and Calculator.

### Supported Deep Links (`WidgetSyncService`)
All home-screen widgets, menu-bar items, and tray shortcuts route through `lib/services/widget_sync_service.dart`:
- `mymoney://add?type=expense`
- `mymoney://add?type=income`
- `mymoney://add?type=transfer`
- `mymoney://markets`
- `mymoney://analytics`
- `mymoney://calculator`

### Android-Only SMS / Notification Auto-Detect
- `AndroidTxDetectorService` (`lib/services/android_tx_detector_service.dart`), `NotificationTransactionParser`, and `TxDetectorSettingsScreen` are **strictly Android-only** (`!kIsWeb && Platform.isAndroid`).
- On iOS, macOS, Windows, and Web, SMS/notification auto-detection is safely disabled due to platform OS restrictions.

---

## Localization (`en`, `hi`, `mr`)

Full UI and User Manual localization powered by `flutter_localizations` and `flutter gen-l10n` (`l10n.yaml`):
- **English (`en`)** — `lib/l10n/app_en.arb`
- **Hindi (`hi` — हिन्दी)** — `lib/l10n/app_hi.arb`
- **Marathi (`mr` — मराठी)** — `lib/l10n/app_mr.arb`

Users can switch languages anytime via `LanguagePickerSheet` (`LocaleService`). After editing any `.arb` file, regenerate Dart localization classes with `flutter gen-l10n`.

---

## Tech Stack

- **UI & Framework:** Flutter (`material_ui`, `flutter_localizations`, `cupertino_icons`)
- **Local Persistence:** `sqflite`, `sqflite_common_ffi`, `sqflite_common_ffi_web`, `shared_preferences`, `flutter_secure_storage`, `path`, `path_provider`
- **Backend & Cloud Sync:** `supabase_flutter` (Auth, PostgreSQL, RLS, Edge Functions, Realtime)
- **Desktop & Widgets:** `home_widget`, `tray_manager`, `window_manager`, SwiftUI `WidgetKit`, Android `AppWidgetProvider`
- **Documents, Scanning & Security:** `syncfusion_flutter_pdf`, `pdf`, `excel`, `file_picker`, `image_picker`, `local_auth`, `crypto`, `qr_flutter`
- **Networking & Notifications:** `http`, `url_launcher`, `flutter_local_notifications`

**Supabase Edge Functions (`supabase/functions/`):**
`admin-api` • `ai-finance-assistant` • `card-offers-assistant` • `market-proxy` • `news-proxy` • `notify-feedback` • `whatsapp-reverse-otp`

---

## Repository Folder Layout

```text
MyMoney/
├── .github/workflows/
│   ├── release-and-deploy.yml   # Windows x64 build + GitHub Pages auto-deploy
│   ├── build-windows.yml        # Legacy Windows matrix workflow
│   └── deploy-web.yml           # Legacy GitHub Pages deploy workflow
├── android/                     # Android app + 4 AppWidgetProvider widgets
├── ios/                         # iOS app + MyMoneyWidgets (WidgetKit)
├── macos/                       # macOS app + MyMoneyWidgets (WidgetKit)
├── windows/                     # Windows desktop runner & CMake build files
├── web/                         # Web entry, manifest, sqlite3.wasm, sqflite_sw.js
├── lib/
│   ├── core/motion/             # Motion transitions & animation primitives
│   ├── database/                # app_database.dart (mymoney.db) & deduplication helper
│   ├── features/                # account, assistant, auth, config, feedback, gst,
│   │                            # news, offers, security, suggestions, sync
│   ├── l10n/                    # app_en.arb, app_hi.arb, app_mr.arb + generated Dart
│   ├── models/                  # Core domain models (incl. refund_record.dart)
│   ├── repositories/            # 14 atomic SQLite repositories
│   ├── screens/                 # 28 app screens (Overview, Analysis, Refunds, etc.)
│   ├── services/                # 35 platform, parser, market, tray & helper services
│   ├── theme/                   # Deep Emerald (#064635) & WCAG contrast helpers
│   ├── utils/                   # Shared utilities
│   ├── widgets/                 # Dashboard layouts, charts, spotlight tutorial, nav bar
│   └── main.dart                # App entrypoint & routing shell
├── supabase/
│   ├── functions/               # 7 Supabase Edge Functions
│   └── migrations/              # 11 PostgreSQL schema & RLS migrations
├── test/                        # Unit and widget test suites
├── docs/                        # Handover and architecture documentation
├── .env.example                 # Safe template for build-time config keys
├── pubspec.yaml                 # Dependencies & app version (1.0.0+1)
├── RELEASE_NOTES.md             # Full v1.0.0 release notes & artifact table
└── README.md                    # This file
```

> **Excluded Internal Folders (`.gitignore`):** `admin_app/` (internal Admin portal deployed **separately to Vercel**), `release_artifacts/`, `.env` / `.env.*` (except `.env.example`), local `backups/`, `.nexus/`, and `supabase/.temp/` are intentionally excluded from the public repository.

---

## Local Development, Testing & Release Builds

```bash
# 1. Clone and install dependencies
git clone https://github.com/pranavagrawalll/MyMoney.git
cd MyMoney
flutter pub get

# 2. Regenerate localizations (after editing lib/l10n/*.arb)
flutter gen-l10n

# 3. Run locally
flutter run

# 4. Static analysis & tests
flutter analyze
flutter test

# 5. Platform release builds
flutter build apk --release
flutter build web --release --base-href "/MyMoney/"
flutter build macos --release
flutter build windows --release
flutter build ios --release --no-codesign
```

### Configuration & Build-Time Defines

You can optionally override defaults via `--dart-define` at build time (never commit real secrets or private keys):

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `OTP_WEBHOOK_URL`
- `WHATSAPP_BUSINESS_NUMBER`

---

## CI/CD Release & GitHub Pages Workflow

The workflow at [`.github/workflows/release-and-deploy.yml`](.github/workflows/release-and-deploy.yml) automates:

1. **Windows (`x64`) Release Build (`windows-latest`):**
   - Sets up Flutter (`subosito/flutter-action@v2`, `channel: stable`, `cache: true`) and enables Windows desktop support.
   - Runs `flutter pub get`, `flutter analyze`, and `flutter build windows --release` (injecting optional `--dart-define` secrets only when non-empty).
   - Packages `build\windows\x64\runner\Release` (plus `x64` VC++ runtime DLLs if missing) into `MyMoney-Windows-x64-release.zip` using PowerShell `Compress-Archive`.
   - Uploads `MyMoney-Windows-x64-release.zip` via `actions/upload-artifact@v4`.
   - Uploads/updates the asset on a GitHub Release (`gh release upload --clobber`) on `release` published, `v*` tag pushes, or manual `workflow_dispatch` with `attach_to_release: true` (using automatic `GITHUB_TOKEN` with `contents: write`).
2. **Main Public Web Build & Deploy (`ubuntu-latest` → GitHub Pages):**
   - Runs `flutter pub get`, `flutter analyze`, and `flutter build web --release --base-href "/MyMoney/"` on pushes to `main` (or manual dispatch with `deploy_web` enabled).
   - Uploads `build/web` via `actions/upload-pages-artifact@v3` and deploys automatically to the `github-pages` environment via `actions/deploy-pages@v4` with `pages: write` and `id-token: write` permissions.

> **Note:** Vercel is used exclusively for the internal **Admin site** (`admin_app/`), which is excluded from this public repository via `.gitignore`. **No `VERCEL_*` secrets are required in GitHub Actions.**

### Optional GitHub Secrets

No secrets are required for GitHub Pages deployment—`GITHUB_TOKEN` and Pages OIDC permissions are provided automatically by GitHub Actions. Optionally configure under **Settings → Secrets and variables → Actions**:

| Secret | Required For | Description |
| :--- | :--- | :--- |
| `SUPABASE_URL` | Optional `--dart-define` | Override the default Supabase project URL at build time. |
| `SUPABASE_ANON_KEY` | Optional `--dart-define` | Override the default Supabase publishable/anon key at build time. |
| `OTP_WEBHOOK_URL` | Optional `--dart-define` | Optional webhook URL for OTP delivery. |
| `WHATSAPP_BUSINESS_NUMBER` | Optional `--dart-define` | Optional public WhatsApp Business number for reverse-OTP flows. |

### Triggering & Checking the Workflow

- **Automatic:** Push to `main` (builds Windows `x64` artifact + deploys public web to GitHub Pages), push a `v*` tag, or publish a GitHub Release (builds & attaches `MyMoney-Windows-x64-release.zip` if the release exists).
- **Manual:** Go to **Actions → Release & Deploy MyMoney → Run workflow** to toggle `deploy_web`, `attach_to_release`, and `release_tag`.
- **Inspect:** View logs and download `MyMoney-Windows-x64-release` from the workflow run's **Artifacts** section.

---

## Disclaimer

MyMoney is a personal finance tracking, budgeting, and educational tool. Market quotes, technical indicators, commodity benchmarks, interest estimates, GSTIN checks, AI assistant responses, and RBI delay-compensation calculations (including `RBI/DPSS/2026-27/484` deadline and `₹100/day` estimates) are provided strictly for **informational and tracking purposes** and do **not** constitute financial, investment, tax, or legal advice. Always verify balances, bank statements, regulatory deadlines, and investment decisions with your bank, official regulatory circulars, or a qualified advisor.
