# MyMoney

<p align="center">
  <strong>Cross-platform personal finance & market-tracking app built with Flutter and Supabase.</strong><br/>
  Deep Emerald (<code>#064635</code>) identity • English, Hindi & Marathi • Native performance across platforms • Zero ads & zero bloat
</p>

<p align="center">
  <a href="https://pranavagrawalll.github.io/MyMoney/">Live Web App</a> •
  <a href="https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.0.0">Download v1.0.0</a>
</p>

---

## Key Features

- **Multi-Account Tracking & Hardened Cloud Sync:** Track Cash, Card, and UPI accounts separately from investments, with local-first **SQLite** storage and **Supabase** (Auth & PostgreSQL) cloud sync hardened with circuit breakers and duplicate detection.
- **Multilingual UI (`en` / `hi` / `mr`):** Full localization support for **English**, **Hindi (हिन्दी)**, and **Marathi (मराठी)** with an in-app language picker.
- **Switchable Dashboard Layouts & Global Search:** Choose between `Clean Bento`, `Portal Glass`, `Analytics Suite`, and `Split Summary` layouts, with animated motion tokens and global in-app search.
- **Home Screen, Desktop & Menu-Bar Widgets:**
  - **Quick-Add & Balance (`Small / Medium`):** Displays total balance (Cash + Card + UPI) with 1-tap `+ Expense`, `+ Income`, `Calculator`, and in-app quick-log dialog deep links.
  - **Monthly Summary & Mini Graph (`Medium / Large`):** Shows Income vs Expense vs Net Savings with a 7-day emerald bar chart.
  - **Live Market Rates (`Medium`):** Watchlist rates (`GOLD`, `SILVER`, `USDINR`, `EURINR`, `GBPINR`, `AEDINR`, `SGDINR`, `JPYINR`) pulled from local cache with % delta.
  - **Recent Transactions (`Large`):** Displays the latest entries with quick-add access.
  - **Windows System Tray Quick-Add:** Live balance tooltip and instant taskbar shortcuts for adding expenses/income, transfers, markets, analytics, and the calculator.
  - **macOS Menu-Bar Quick Access:** Native menu-bar status item showing live balance with quick actions for Expense, Income, Market Watch, and opening MyMoney.
- **In-App Widget Settings:** Toggle auto-sync, manually trigger refreshes with last-synced timestamps, pin widgets, and select up to 4 market symbols under **Settings → Widgets & Quick Access**.
- **Interactive Charts & Market Watch:** Dedicated **Market Watch** and **Graphs** views featuring zoomable/scrollable chart viewports, universal `TimeUnit` selector, technical indicators, copper/scrap market sections, and cached currency/commodity rates.
- **Complete Personal Finance Suite:**
  - **Smart Analytics, Budgeting & Emergency Fund:** Monthly summaries, category breakdowns, calendar view, budget alerts, and a dedicated emergency fund ledger (excluded from standard budgets).
  - **Safekeeping, Lending & Refunds:** Track safekeeping entries (with undo), lending entries with alerts, and refund tracking with interest calculation.
  - **Autopay, Savings Goals & Coins:** Realtime autopay mandate alerts, savings goals, and a bill/coin ledger.
  - **Household Groups:** Shared household sync across members.
  - **GST Awareness & Bill Scan:** Built-in GSTIN validator and bill scanning with native OCR/permissions bridges.
  - **Smart Rules, Calculator, News & Offers:** Automated categorization rules, built-in smart calculator, finance news, personalized suggestions / smart allocation planner, finance assistant, and card/student offers.
- **Bank Statement Import & Data Export:** Import transactions from **PDF** and **Excel** bank statements (plus CAS PDF portfolio parsing), and export your records anytime.
- **Security & Account Management:** Profile photo editing, persistent **App Lock** (biometric & password unlock), **TOTP**, phone linking, reverse WhatsApp OTP verification, secure session storage, and **Trash / Undo Delete**.
- **SMS / Notification Auto-Detect (Android only):** Automatic transaction parsing on Android. *(Not available on iOS due to OS-level privacy restrictions.)*
- **Admin Web Console:** Separate `admin_app/` deployed on Vercel.

---

## Accounting Principles

- **Total Balance = Cash + Card + UPI only.** Investment holdings and market values are tracked separately and never added to Total Balance.
- **Investment BUY:** Reduces the selected money account and counts as an investment expense without double-counting.
- **Investment SELL:** Credits proceeds to the selected money account and reduces holding quantity (over-selling is blocked).
- **Transfers:** Move money between Cash/Card/UPI without inflating income/expense or changing Total Balance.
- **Emergency Transactions:** Deduct from the selected account, require a reason, and are excluded from standard budget limits/usage.

---

## Downloads (`v1.0.0`)

| Platform | File | Architecture | Notes |
| :--- | :--- | :--- | :--- |
| **Android** | `MyMoney-Android-release.apk` | Universal | Download and open to install (enable *Install unknown apps* if prompted). |
| **macOS** | `MyMoney-macOS-release.zip` | Universal / `arm64` | Extract and drag `mymoney.app` into `/Applications`. |
| **Windows (64-bit)** | `MyMoney-Windows-x64-release.zip` | `x64` | Extract the full archive and run `mymoney.exe`. *(ARM64 builds are also produced by GitHub Actions; Flutter does not support 32-bit `x86` Windows.)* |
| **iOS** | `MyMoney-iOS-release.zip` | `arm64` | Pre-built archive (unsigned/source build via Xcode to attach `MyMoneyWidgets` and sign with your Apple Developer Team). |
| **Web (Static)** | `MyMoney-Web-release.zip` | Browser | Pre-built bundle configured with `--base-href /MyMoney/`. |

> **Live Web App:** [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/)

---

## Widget Deep Links

All native widgets, the macOS menu bar, and the Windows system tray support direct navigation into the app:

- `mymoney://add?type=expense` — Quick-add expense
- `mymoney://add?type=income` — Quick-add income
- `mymoney://add?type=transfer` — Transfer funds
- `mymoney://markets` — Live Market Rates
- `mymoney://analytics` — Analytics & Summary
- `mymoney://calculator` — Smart Calculator

---

## Tech Stack

- **Frontend:** Flutter (Android, iOS, macOS, Windows, Web) with `flutter_localizations` (`en`, `hi`, `mr`)
- **Local Storage:** SQLite (`sqflite`, `sqflite_common_ffi`, `sqflite_common_ffi_web`) + `flutter_secure_storage`
- **Backend & Sync:** Supabase (Auth & PostgreSQL)
- **Widgets & Desktop Integration:**
  - `home_widget` (`^0.11.0`) for Android & iOS/macOS WidgetKit data sharing
  - Android native `AppWidgetProvider`s & XML layouts (`#064635` Deep Emerald theme)
  - SwiftUI `WidgetKit` extensions (`MyMoneyWidgets`) for iOS & macOS via App Group `group.com.mymoney.widgets`
  - `tray_manager` (`^0.9.2`) & `window_manager` (`^0.7.2`) for Windows System Tray & macOS Menu Bar
- **Documents & Media:** `syncfusion_flutter_pdf`, `pdf`, `excel`, `file_picker`, `image_picker`, `qr_flutter`
- **Security:** `local_auth`, `crypto`, `flutter_secure_storage`
- **CI/CD:** GitHub Actions (automated multi-arch Windows `x64`/`arm64` matrix & GitHub Pages Web deployment)
- **Admin Console:** Separate `admin_app/` hosted on Vercel

---

## Building from Source

```bash
git clone https://github.com/pranavagrawalll/MyMoney.git
cd MyMoney
flutter pub get
flutter run
```

### Verification Commands

```bash
flutter analyze
flutter test
flutter build ios --release --no-codesign
```

### iOS & macOS WidgetKit Setup (One-Time in Xcode)

1. Open `ios/Runner.xcworkspace` (or `macos/Runner.xcworkspace`).
2. **File → New → Target → Widget Extension** → name it `MyMoneyWidgets` (uncheck *Include Configuration App Intent*).
3. Replace the generated Swift file, `Info.plist`, and `.entitlements` with the ready-made files under `ios/MyMoneyWidgets/` (or `macos/MyMoneyWidgets/`).
4. Under **Signing & Capabilities** for both **Runner** and **MyMoneyWidgets**:
   - Select your Apple Developer **Team**.
   - Ensure **App Groups** contains `group.com.mymoney.widgets` (if changed, update `WidgetSyncService.appGroupId` in `lib/services/widget_sync_service.dart` and `MyMoneyWidgetConfig.appGroupId` in `MyMoneyWidgets.swift` to match).
5. Build and run on your device or simulator.

---

## Repository Structure

```text
mymoney/
├── lib/
│   ├── main.dart
│   ├── core/motion/                     # Motion tokens, transitions & scroll reveal
│   ├── database/                        # SQLite app database & deduplication helpers
│   ├── features/                        # Auth, Account, Sync, Security, GST, News, Offers, Suggestions, Config, Feedback
│   ├── l10n/                            # English (en), Hindi (hi), Marathi (mr) ARB & generated localizations
│   ├── models/                          # Domain & ledger models
│   ├── repositories/                    # Atomic SQLite repositories
│   ├── screens/                         # 27+ feature screens (Overview, Markets, Safekeeping, Lending, Household, GST, Widgets, etc.)
│   ├── services/                        # Sync, OCR/Bill Scan, Widgets, Windows Tray, macOS Menu Bar, Market & Indicator services
│   ├── theme/                           # Deep Emerald app theme
│   ├── utils/                           # Currency formatter, TimeUnit, selection helpers
│   └── widgets/                         # Dashboard layouts, interactive charts, quick-log dialog & shared UI
├── android/app/src/main/
│   ├── kotlin/com/example/mymoney/      # AppWidgetProviders, OCR/permissions bridges & helpers
│   └── res/                             # Emerald widget layouts & metadata
├── ios/MyMoneyWidgets/                  # SwiftUI WidgetKit extension files
├── macos/MyMoneyWidgets/                # macOS WidgetKit extension files
├── windows/                             # Windows runner & CMakeLists.txt
├── admin_app/                           # Vercel-deployed Admin Web Console
├── supabase/                            # Supabase backend config & migrations
├── test/                                # Unit, repository, localization & widget regression tests
└── .github/workflows/
    ├── build-windows.yml                # Multi-arch x64 / arm64 matrix
    └── deploy-web.yml                   # GitHub Pages Web deployment
```

---

## Disclaimer

MyMoney is for educational, personal tracking, and informational purposes only. It is not financial or investment advice and is not SEBI-registered. Always verify live market rates, card terms, and offer eligibility directly with official providers.
