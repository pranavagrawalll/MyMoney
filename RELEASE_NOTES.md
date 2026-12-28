# MyMoney `v1.0.0` — Full Release Notes

**Release Version:** `1.0.0+1`  
**Live Public Web App:** [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/)  
**Repository:** [https://github.com/pranavagrawalll/MyMoney](https://github.com/pranavagrawalll/MyMoney)  
**Platforms:** Android • iOS • macOS • Windows (`x64`) • Web  
**Languages:** English (`en`) • Hindi (`hi` — हिन्दी) • Marathi (`mr` — मराठी)

---

## Overview

**MyMoney `v1.0.0`** is the complete first major release of the local-first, cross-platform personal finance, wealth tracking, and market-watch suite built with Flutter and Supabase. Every account is strictly isolated inside local SQLite (`mymoney.db`) with atomic repository-level transactions, account-scoped preferences, and optional Supabase cloud sync hardened with Row Level Security (RLS) and circuit-breaker polling fallback.

---

## Download Artifacts (`v1.0.0`)

| Platform | Artifact File | Architecture / Target | Approx. Size | Notes |
| :--- | :--- | :--- | :--- | :--- |
| **Android** | `MyMoney-Android-release.apk` | Universal | 118 MB | Download and open to install (allow *Install unknown apps* if prompted). Includes 4 home-screen widgets and Android-only SMS/notification auto-detect. |
| **macOS** | `MyMoney-macOS-release.zip` | Universal / `arm64` | 29 MB | Extract and drag `mymoney.app` into `/Applications`. Includes `MyMoneyWidgets` WidgetKit extension and Menu-Bar quick-access status item. |
| **Windows (64-bit)** | `MyMoney-Windows-x64-release.zip` | `x64` | 18 MB | Extract the entire archive and run `mymoney.exe`. Built on `windows-latest` CI with VC++ runtime DLLs bundled if missing. Includes System Tray quick-access menu. |
| **iOS** | `MyMoney-iOS-release.zip` | `arm64` | 13 MB | Unsigned build; sign via Xcode to install and attach the `MyMoneyWidgets` WidgetKit extension. |
| **Web (Public)** | `MyMoney-Web-release.zip` | Browser (CanvasKit + WASM SQLite) | 15 MB | Static web bundle built with `--base-href "/MyMoney/"`. Live at [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/). |
| **Admin Web (Internal)** | `MyMoney-Admin-Web-release.zip` | Browser (Internal Portal) | 14 MB | Separate internal admin portal (`admin_app/` excluded from public repo via `.gitignore`; deployed separately to Vercel). |

---

## Core Accounting Rules

- **Total Balance = Cash + Card + UPI only.** Investment holdings and market values are kept strictly separate and are **never** added to Total Balance.
- **Investment BUY:** Deducts from the selected money account and records an investment expense in expense views (no double-counting; invested principal is never counted as savings).
- **Investment SELL:** Credits sale proceeds to the selected money account and decreases holding quantity (over-selling is blocked).
- **Transfers:** Move funds between `Cash`, `Card`, and `UPI` without inflating income, expenses, or Total Balance.
- **Emergency Transactions:** Deduct from the selected account, require a non-empty reason, and are strictly excluded from standard budget limits and usage.

---

## Complete Feature Breakdown

### 1. Deep Emerald Theme & Switchable Dashboard Layouts
- Signature **Deep Emerald (`#064635`)** palette (`lib/theme/app_theme.dart`) with WCAG contrast helpers (`contrastRatio`, `bestOnColor`, `bestOnSurfaces`, `ensureContrastOnSurfaces`) across light, dark, and custom user-selected colors.
- **Four switchable dashboard layouts** on the Home / Overview screen (`DashboardLayoutPreset`):
  - **Clean Bento** (`CleanBentoDashboardLayout`)
  - **Portal Glass** (`PortalGlassDashboardLayout`)
  - **Analytics Suite** (`AnalyticsSuiteDashboardLayout`)
  - **Split Summary** (`SplitSummaryDashboardLayout`)
- Global search (`app_global_search.dart`), quick actions, account cards (`AccountsManagerSheet`), savings goals (`SavingsGoalRepository`), and recent activity.
- Responsive shell: mobile bottom navigation bar with always-visible word-wise wrapping labels (`maxLines: 2`) and desktop sidebar navigation.

### 2. Transactions, Calendar, Duplicate Detection, Undo & Trash
- Multi-filter transaction ledger (`transactions_screen.dart`): filter by type, payment method, account, category, date range, and amount.
- Split transactions (`SplitTransactionSheet` / `SplitRepository`) and bulk selection tools.
- Dedicated **Calendar View** (`calendar_screen.dart`) showing daily activity at a glance.
- Automatic duplicate-charge detection (`DuplicateDetectionService` & `transaction_deduplication_helper.dart`) linked to duplicate-refund tracking.
- Soft-delete recovery via **Undo** toast (`UndoDeleteToast`) and full **Trash** screen (`trash_screen.dart` / `TrashService`).

### 3. Unified Analysis Workspace & Embedded Sub-Features
All companion trackers run **inline inside the Analysis workspace** (`analysis_screen.dart`) without jarring full-screen detours:
- **Analytics:** Monthly and overall savings, invested principal (separated from liquid balance), commitments snapshot, income vs. expense ratio bars, account and category breakdowns, and interactive charts.
- **Budgets (`budget_screen.dart`):** Overall monthly spending caps and per-category limits with threshold alerts (`BudgetAlertService`).
- **Emergency (`emergency_screen.dart`):** Isolated emergency expense log requiring a non-empty reason and excluded from standard budget usage.
- **Refunds (`refund_tracker_screen.dart`):** General and duplicate-charge refund tracker with switchable **Standard** and **RBI Protection** modes.
- **Autopay (`autopay_screen.dart`):** Recurring mandates, EMIs, and subscriptions with upcoming alerts (`AutopayAlertService`) and Supabase realtime support.
- **Lending & Borrowing (`lending_screen.dart`):** Embedded IOU ledger (`lent` / `borrowed`), interest modes (`none` / `simple` / `compound`), partial repayments, reminders (`LendingAlertService`), and a Loan EMI Calculator.
- **Safekeeping (`safekeeping_screen.dart`):** Embedded ledger for money kept with/for others (`given` / `taken`) with **Mark Returned** and **Undo**.
- **Individuals (`individuals_screen.dart`):** Unified per-person net balance aggregated across Lending, Safekeeping, and Household entries.

### 4. Refunds & RBI Protection Mode (`RBI/DPSS/2026-27/484`)
Full support for the **RBI Digital Payments – Customer Protection Directions, 2026 (`RBI/DPSS/2026-27/484`, effective Dec 24, 2026)** inside `RefundModePreferences`, `RefundRecord`, and `RefundInterestService`:
- **Switchable Modes:** **Standard Mode** vs. **RBI Protection Mode**.
- **`T + 1` Calendar Day Deadline:** UPI P2P Transfer (`upi_p2p`), IMPS Transfer (`imps`), and Card-to-Card Transfer (`card_to_card`).
- **`T + 5` Calendar Day Deadline:** UPI Merchant Payment (`upi_merchant`), ATM Cash Withdrawal (`atm_cash`), and Card PoS / E-commerce (`card_pos_ecom`).
- **Lifecycle Statuses:** `withinDeadline`, `overdue`, `refundedOnTime`, and `refundedLate`.
- **Delay Compensation:** Automatic **`₹100/day`** (`rbiDailyCompensationInr`) estimation for each overdue day past `T + 1` or `T + 5`.
- **Expected Refund (No Interest):** `effectiveExpectedRefund()` / `finalExpectedAmount()` computes base refund + RBI delay compensation (**interest is never added** to Expected Refund).
- **Optional Interest Breakdown (Opportunity Cost):**
  - **Est. Interest (Simple):** Computed on the **original blocked amount** over the days held (`estimatedInterest()`).
  - **Compound Interest (Daily):** Computed on the **increasing daily amount** (`compoundInterestOnIncreasingDailyAmount()`).
- **Reference Rate Sources:** Fetches live public benchmarks via `market-proxy` (RBI policy rate → World Bank → SBI savings rate) with editable custom rate override (`0%–50% p.a.`) and default indicative `6.00% p.a.` fallback.

### 5. Smart Rules, Suggestions, What-If Simulator, Coins Ledger & Smart Allocation
- **Smart Rules Engine (`smart_rules_screen.dart`, `smart_rules_engine.dart`):** Auto-categorization rules with `contains`, `prefix`, and `regex` match types (`RuleMatchType`).
- **Personalized Suggestions (`suggestions_screen.dart`, `lib/features/suggestions/`):** Spending insights and actionable saving recommendations.
- **What-If Simulator:** Interactive percentage cutback simulator projecting potential savings.
- **Smart Allocation Planner (`SmartAllocationPlannerCard`):** Structured allocation planning for surplus income.
- **Asset Education Profiles:** Risk disclosures and educational growth context.
- **Coins Ledger (`CoinsRepository`):** Tracks reward/savings coins locally in SQLite.

### 6. Finance News, AI Assistant, Offers & Utility Tools
- **Finance News (`lib/features/news/`):** Toggleable headlines via `news-proxy` Edge Function.
- **AI Finance Assistant (`finance_assistant_screen.dart`):** Conversational guidance via `ai-finance-assistant` Edge Function.
- **Card & Student Offers (`lib/features/offers/`):** Curated student offers and AI-powered card offers via `card-offers-assistant`.
- **Smart Calculator & Multi-Currency FX (`smart_calculator_screen.dart`, `SmartCalculatorEngine`, `CurrencyExchangeService`, `MultiCurrencyLedger`).**
- **In-App Feedback (`feedback_screen.dart`, `notify-feedback`)** and **Terms & Conditions (`terms_and_conditions_screen.dart`)**.

### 7. Investments, Market Watch, Technical Charts & Commodity Benchmarks
- **Portfolio Tracking (`investment_screen.dart`, `InvestmentRepository`):** Gold, Silver, Stocks, Mutual Funds, ETFs, and CAS PDF imports—strictly separated from liquid Total Balance.
- **Market Watch (`market_watch_screen.dart`, `investment_market_watch.dart`):** Live public quotes via `market-proxy` with zero paid APIs and zero synthetic/estimated quotes.
- **Physical Copper & Copper Scrap Benchmarks:** Dedicated sections (`CopperBenchmarkService`, `CopperScrapMarketService`) backed only by verified live sources.
- **Analytical Graphs & Technical Indicators (`technical_indicators.dart`):** Zoomable price history charts supporting:
  - Overlays: `SMA 20`, `EMA 9`, `EMA 20`, `Bollinger Bands (20, 2)`, `VWAP`
  - Oscillators: `RSI (14)`, `MACD (12, 26, 9)`

### 8. Statement Import, CAS Import, OCR Bill Scan, GSTIN Check & Export
- **Bank Statement Import (`BankStatementParserService`, `StatementAnalysisService`):** PDF and Excel parsing with desktop drag-and-drop (`statement_drop_zone_dialog.dart`) and pre-import review.
- **CAS PDF Import (`CasPdfParserService`, `CasRepository`):** Automated portfolio ingestion from CAS statements.
- **OCR Bill / Receipt Scanning (`BillScanService`, `bill_widgets.dart`):** Image capture/pick workflow to prefill entries.
- **GSTIN Validator & GST Awareness (`gstin_validator.dart`, `gst_awareness_screen.dart`):** Format and checksum validation for Indian GSTINs.
- **Data Export (`export_data_screen.dart`, `DataExportService`):** Export financial data and reports including PDF generation.

### 9. Household Groups & Supabase Cloud Sync
- **Household Groups (`household_screen.dart`, `HouseholdSyncService`, `20261224000000_household_groups.sql`):** Shared household expenses and per-member balances.
- **Supabase Cloud Sync (`lib/features/sync/`):** Optional cross-device sync backed by Supabase Auth, PostgreSQL RLS hardening (`20261223000000_cloud_sync_rls_hardening.sql`), `CircuitBreaker`, and automatic polling fallback if realtime drops.
- **Edge Functions (`supabase/functions/`):** `admin-api`, `ai-finance-assistant`, `card-offers-assistant`, `market-proxy`, `news-proxy`, `notify-feedback`, `whatsapp-reverse-otp`.

### 10. Spotlight Guided Tutorials & Searchable User Manual
- **Permission-First Spotlight Tutorials (`page_tutorial_overlay.dart`, `TutorialPreferences`, `PermissionOnboardingService`):**
  - Never precede or overlap active OS permission prompts.
  - 4 non-overlapping scrim bands keep the spotlighted control bright and re-dim smoothly on **Next**.
  - Enabled by default across main tabs and embedded sub-tabs (*Budgets*, *Emergency*, *Refunds*, *Autopay*, *Lending & Borrowing*, *Safekeeping*, *Individuals*, *Market Watch*, *Analytical Graphs*).
  - **Skip** disables tutorials **only** for that specific `pageKey`.
  - Global toggle and **Reset all** available under **More → Tutorials**.
- **In-App User Manual (`user_manual_screen.dart` under `More`):**
  - 6 detailed chapters covering Navigation, Balance Separation, Refunds & RBI Rules, Investments & Suggestions, Tutorials & Permissions, and Security/Sync/Troubleshooting.
  - Searchable with live filtering, category chips, Expand/Collapse All, and localized `en` / `hi` / `mr` content.

### 11. Security, Auth & App Lock
- **Account Isolation & Secure Storage:** `AccountStorageService` + `SecureSessionStorage` (`flutter_secure_storage`).
- **App Lock (`AppLockService`, `AppLockScreen`, `local_auth`):** Biometric and passcode lock support.
- **Auth & Verification:** Password hashing (`PasswordHasher`), password change/reset, **TOTP 2FA** (`TotpSetupDialog` + `qr_flutter`), **Phone Linking** (`PhoneLinkDialog`), **Reverse WhatsApp OTP** (`ReverseWhatsAppOtpService` / `whatsapp-reverse-otp`), and localized **Email OTP Spam / Junk Folder Notice**.

### 12. Widgets, Desktop Trays, Deep Links & Platform Guards
- **Android Widgets (`AppWidgetProvider`):** Quick Balance & Quick-Add, Monthly Summary, Market Rates, Recent Transactions.
- **iOS & macOS WidgetKit (`MyMoneyWidgets`):** Native SwiftUI widgets (`ios/MyMoneyWidgets/`, `macos/MyMoneyWidgets/`).
- **macOS Menu Bar (`MacOsMenuBarService`) & Windows System Tray (`WindowsTrayService`):** Live liquid balance display and instant quick-action shortcuts.
- **Deep Links (`WidgetSyncService`):**
  - `mymoney://add?type=expense`
  - `mymoney://add?type=income`
  - `mymoney://add?type=transfer`
  - `mymoney://markets`
  - `mymoney://analytics`
  - `mymoney://calculator`
- **Android-Only SMS/Notification Auto-Detect:** `AndroidTxDetectorService` is strictly guarded for Android (`!kIsWeb && Platform.isAndroid`). Safely disabled on iOS, macOS, Windows, and Web.

### 13. Full Localization (`en`, `hi`, `mr`)
- Complete translations in `lib/l10n/app_en.arb`, `lib/l10n/app_hi.arb`, and `lib/l10n/app_mr.arb` generated via `flutter gen-l10n`, switchable in-app with `LanguagePickerSheet`.

---

## CI/CD & Deployment Architecture

- **Public Website:** Automatically built (`flutter build web --release --base-href "/MyMoney/"`) and deployed to **GitHub Pages** (`actions/upload-pages-artifact@v3` + `actions/deploy-pages@v4`) via [`.github/workflows/release-and-deploy.yml`](.github/workflows/release-and-deploy.yml) on pushes to `main`.
- **Windows (`x64`) Release:** Automatically built on `windows-latest`, packaged into `MyMoney-Windows-x64-release.zip`, uploaded as a workflow artifact, and optionally attached/updated on GitHub Releases (`release` published, `v*` tag pushes, or manual `attach_to_release` dispatch).
- **Admin Portal (`admin_app/`):** Excluded from the public repository via `.gitignore` and deployed **separately to Vercel**. No `VERCEL_*` secrets are required in GitHub Actions.

---

## Disclaimer

MyMoney is a personal finance tracking, budgeting, and educational tool. Market quotes, technical indicators, commodity benchmarks, interest estimates, GSTIN checks, AI assistant responses, and RBI delay-compensation calculations (including `RBI/DPSS/2026-27/484` deadline and `₹100/day` estimates) are provided strictly for **informational and tracking purposes** and do **not** constitute financial, investment, tax, or legal advice. Always verify balances, bank statements, regulatory deadlines, and investment decisions with your bank, official regulatory circulars, or a qualified advisor.
