# MyMoney

<p align="center">
  <strong>Cross-platform personal finance, wealth &amp; market-tracking suite built with Flutter and Supabase.</strong><br/>
  Deep Emerald (<code>#064635</code>) identity • English, Hindi &amp; Marathi • Local-first SQLite + Cloud Sync • Zero ads &amp; zero bloat
</p>

<p align="center">
  <a href="https://pranavagrawalll.github.io/MyMoney/">Live Web App</a> •
  <a href="https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.0.0">Download v1.0.0</a>
</p>

---

## Overview & Supported Platforms

**MyMoney** is a privacy-focused, local-first personal finance suite designed to run seamlessly across:

- **Android** & **iOS** (mobile bottom navigation with always-visible word-wise wrapping labels)
- **macOS** & **Windows** (desktop shell, resizable sidebar, menu-bar / system-tray quick access)
- **Web** (CanvasKit / responsive browser experience)

All accounts remain strictly isolated in local SQLite (`mymoney.db`) with account-scoped preferences and optional **Supabase** cloud sync hardened with circuit breakers and automatic polling fallback if realtime drops.

Full localization is included for **English (`en`)**, **Hindi (`hi` — हिन्दी)**, and **Marathi (`mr` — मराठी)** with an in-app language picker.

---

## Core Features & Embedded Workspace Tools

- **Home / Overview:** Liquid **Total Balance** (`Cash + Card + UPI`), quick actions (Add Transaction, Transfer, Emergency, Import Statement), monthly budget & savings goal progress, individual account cards, and recent activity. Supports switchable layouts (`Clean Bento`, `Portal Glass`, `Analytics Suite`, `Split Summary`) and global search.
- **Transactions:** Multi-filter search (type, method, account, category, date range, amount), **List** and **Calendar** views, bank statement import (**PDF / Excel**), receipt / bill scanning with GSTIN validation, automatic duplicate-charge detection, bulk selection, and safe **Undo** / **Trash** recovery.
- **Analysis (Unified Embedded Workspace):** All sub-tabs stay integrated inside the main app shell—no jarring full-screen detours:
  - **Analytics:** Monthly & overall savings, invested principal (kept separate), commitments snapshot, income vs. expense ratio bars, account & category breakdowns, and interactive charts.
  - **Budgets:** Overall monthly limits and per-category caps with overspending alerts.
  - **Emergency:** Dedicated log of emergency expenses requiring a reason and strictly excluded from standard budgets.
  - **Refunds:** Standard & **RBI Protection Mode** tracker for failed or delayed reversals.
  - **Autopay:** Recurring mandates, EMIs, and subscriptions with upcoming alerts.
  - **Lending & Borrowing:** Embedded IOU ledger (lent/borrowed, partial repayments, reminders) plus built-in Loan EMI Calculator.
  - **Safekeeping:** Embedded ledger for money kept with/for others with Mark Returned and Undo.
  - **Individuals:** Unified per-person net balance across Lending, Safekeeping, and Household entries.
- **Investment & Market Watch:** Portfolio tracking (Gold, Silver, Stocks, Mutual Funds, ETFs, CAS PDF import), live free public market quotes (no paid APIs, no synthetic quotes), **Market Watch**, and zoomable **Analytical Graphs** with technical indicators.
- **Suggestions & What-If Simulator:** Practical expense-saving insights, percentage cutback simulator, Smart Allocation planner, and educational growth notes with risk disclosures.
- **Finance News:** Optional toggleable personal finance and market headlines.
- **More:** Language picker, Account & Security (App Lock, password, biometric, TOTP, phone linking), AI Finance Assistant, Smart Calculator & FX, GST Tools, Household Groups, Smart Rules, Offers, Export Data, Trash recovery, **Guided Tutorials** toggle / reset, and the searchable in-app **User Manual**.

---

## Non-Negotiable Accounting Rules

- **Total Balance = Cash + Card + UPI only.** Investment holdings and market values are strictly separate and are **never** added to Total Balance.
- **Investment BUY:** Reduces the selected money account and counts as an investment expense (never counted as savings).
- **Investment SELL:** Credits sale proceeds to the selected money account and reduces holding quantity (over-selling is blocked).
- **Transfers:** Move money between Cash, Card, and UPI without inflating income, expenses, or Total Balance.
- **Emergency Transactions:** Deduct from the selected account, require a non-empty reason, and are strictly excluded from standard budget limits/usage.

---

## Refunds & RBI Protection Mode (`RBI/DPSS/2026-27/484`)

MyMoney includes switchable **Standard Mode** and **RBI Protection Mode** (`RBI/DPSS/2026-27/484`, effective Dec 24, 2026) inside **Analysis → Refunds** (and the standalone Refund Tracker route):

- **`T + 1` Deadline:** P2P UPI, IMPS, and Card-to-Card reversals.
- **`T + 5` Deadline:** Merchant UPI, failed ATM withdrawals, and PoS / E-commerce failed transactions.
- **Delay Compensation:** Automatically estimates **`₹100/day`** for each day overdue past `T + 1` or `T + 5`.
- **Expected Refund Formula:**
  - `Expected Refund = Original Amount + Compensation` (**no interest added**).
- **Interest Breakdown Dropdown (Optional Opportunity Cost):**
  - **Est. Interest (Simple):** Calculated on the original blocked amount over the days held.
  - **Compound Interest (Daily):** Calculated on the increasing daily balance so users can compare opportunity cost fairly without distorting Expected Refund totals.

---

## Onboarding, UX & Help

- **Mobile Bottom Navigation:** Always displays every icon label on mobile widths and wraps multi-word labels word-wise (`maxLines: 2`) without mid-word breaks.
- **Permission-First Guided Tutorials:**
  - Tutorials **never** precede or overlap an active permission prompt.
  - Spotlight cutouts use 4 non-overlapping scrim bands so the active control stays bright and re-dims cleanly when tapping **Next**.
  - Enabled by default on **both main tabs and sub-tabs** (*Budgets*, *Emergency*, *Refunds*, *Autopay*, *Lending & Borrowing*, *Safekeeping*, *Individuals*, *Market Watch*, *Analytical Graphs*).
  - **Skip** disables the tutorial **only** for that specific page/sub-tab.
  - Re-enable globally or **Reset all** anytime under **More → Tutorials**.
- **In-App User Manual (`More → User Manual`):**
  - Detailed 6-chapter guide covering Navigation, Balance Separation, Refunds & RBI Rules, Investments & Suggestions, Tutorials & Permissions, and Security/Sync/Troubleshooting.
  - Searchable with live filtering, category chips, Expand/Collapse All, and localized `en` / `hi` / `mr` content.
- **Email OTP Spam / Junk Notice:** Localized (`en`, `hi`, `mr`) reminder displayed during email OTP verification instructing users to check their **Spam / Junk** folder before requesting a resend.

---

## Home Screen, Desktop & Menu-Bar Widgets

- **Android & iOS/macOS Widgets (`home_widget` / WidgetKit):** Quick-Add & Balance, Monthly Summary & Mini Graph, Live Market Rates, and Recent Transactions.
- **Windows System Tray & macOS Menu Bar:** Live balance status and instant shortcuts for Expense, Income, Transfer, Live Markets, Analytics, and Calculator.
- **Deep Links:**
  - `mymoney://add?type=expense`
  - `mymoney://add?type=income`
  - `mymoney://add?type=transfer`
  - `mymoney://markets`
  - `mymoney://analytics`
  - `mymoney://calculator`

---

## Downloads (`v1.0.0`)

| Platform | File | Architecture | Notes |
| :--- | :--- | :--- | :--- |
| **Android** | `MyMoney-Android-release.apk` | Universal | Download and open to install (enable *Install unknown apps* if prompted). |
| **macOS** | `MyMoney-macOS-release.zip` | Universal / `arm64` | Extract and drag `mymoney.app` into `/Applications`. |
| **Windows (64-bit)** | `MyMoney-Windows-x64-release.zip` | `x64` | Extract the full archive and run `mymoney.exe`. |
| **iOS** | `MyMoney-iOS-release.zip` | `arm64` | Unsigned build; sign via Xcode to attach `MyMoneyWidgets`. |
| **Web (Static)** | `MyMoney-Web-release.zip` | Browser | Pre-built bundle configured with `--base-href /MyMoney/`. |

> **Live Web App:** [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/)

---

## Tech Stack

- **Frontend:** Flutter (Android, iOS, macOS, Windows, Web) with `flutter_localizations` (`en`, `hi`, `mr`)
- **Local Storage:** SQLite (`sqflite`, `sqflite_common_ffi`, `sqflite_common_ffi_web`) + `flutter_secure_storage`
- **Backend & Cloud Sync:** Supabase (Auth & PostgreSQL)
- **Desktop & Widgets:** `home_widget`, `tray_manager`, `window_manager`, SwiftUI `WidgetKit`, Android `AppWidgetProvider`
- **Documents & Security:** `syncfusion_flutter_pdf`, `pdf`, `excel`, `file_picker`, `image_picker`, `local_auth`, `crypto`

---

## Development, Testing & Release Builds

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

# 5. Release builds
flutter build apk --release
flutter build web --release --base-href /MyMoney/
flutter build macos --release
flutter build windows --release
flutter build ios --release --no-codesign
```

### Configuration & Security

- Configure Supabase connection parameters via `--dart-define` / environment configuration at build time.
- Never commit API keys, service-role secrets, signing certificates, or private local files.

---

## CI/CD Release & Web Deployment

The workflow at [`.github/workflows/release-and-deploy.yml`](.github/workflows/release-and-deploy.yml) automates:

1. **Windows (`x64`) Release Build (`windows-latest`):** Runs `flutter pub get`, `flutter analyze`, `flutter build windows --release`, packages `build\windows\x64\runner\Release` into `MyMoney-Windows-x64-release.zip`, uploads it as a workflow artifact, and optionally uploads/updates it on a GitHub Release (on `release` published, `v*` tag pushes, or manual dispatch with `attach_to_release` enabled).
2. **Main Public Web Build & Deploy (`ubuntu-latest` → GitHub Pages):** Builds `build/web` with `--base-href "/MyMoney/"` on pushes to `main` (or manual dispatch with `deploy_web` enabled) and deploys it automatically to **GitHub Pages** (`actions/upload-pages-artifact@v3` + `actions/deploy-pages@v4`).

> **Note:** Vercel is used exclusively for the internal **Admin site** (`admin_app/`), which is excluded from this public repository via `.gitignore`. No `VERCEL_*` secrets are required in GitHub Actions.

### Optional GitHub Secrets

No secrets are required for GitHub Pages deployment—`GITHUB_TOKEN` and Pages OIDC permissions are provided automatically by GitHub Actions. You can optionally add these under **Settings → Secrets and variables → Actions** to override defaults at build time:

| Secret | Required For | Description |
| :--- | :--- | :--- |
| `SUPABASE_URL` | Optional `--dart-define` | Override the default Supabase project URL at build time. |
| `SUPABASE_ANON_KEY` | Optional `--dart-define` | Override the default Supabase publishable/anon key at build time. |
| `OTP_WEBHOOK_URL` | Optional `--dart-define` | Optional webhook URL for OTP delivery. |
| `WHATSAPP_BUSINESS_NUMBER` | Optional `--dart-define` | Optional public WhatsApp Business number for reverse-OTP flows. |

> `GITHUB_TOKEN` is provided automatically by GitHub Actions and is used with `contents: write` on the Windows job when attaching `MyMoney-Windows-x64-release.zip` to a GitHub Release.

### Triggering & Checking the Workflow

- **Automatic:** Push to `main` (builds Windows `x64` artifact + deploys public web to GitHub Pages), push a `v*` tag, or publish a GitHub Release (builds & attaches `MyMoney-Windows-x64-release.zip` if the release exists).
- **Manual:** Go to **Actions → Release & Deploy MyMoney → Run workflow** to toggle `deploy_web`, `attach_to_release`, and `release_tag`.
- **Inspect:** View build logs and download `MyMoney-Windows-x64-release` directly from the workflow run's **Artifacts** section.
