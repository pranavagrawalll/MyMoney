# MyMoney

<p align="center">
  <strong>Cross-platform personal finance & market-tracking app built with Flutter and Supabase.</strong><br/>
  Deep Emerald (<code>#064635</code>) identity • Native performance across platforms • Zero ads & zero bloat
</p>

<p align="center">
  <a href="https://pranavagrawalll.github.io/MyMoney/">Live Web App</a> •
  <a href="https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.0.0">Download v1.0.0</a>
</p>

---

## Key Features

- **Multi-Account Tracking & Cloud Sync:** Sync transactions, budgets, and accounts across Android, iOS, macOS, Windows, and Web powered by **Supabase** (Auth & PostgreSQL).
- **Home Screen & Desktop Widgets:**
  - **Quick-Add & Balance (`Small / Medium`):** Displays total balance (Cash + Card + UPI) with 1-tap `+ Expense`, `+ Income`, and `Calculator` deep-link buttons.
  - **Monthly Summary & Mini Graph (`Medium / Large`):** Shows Income vs Expense vs Net Savings with a 7-day emerald bar chart.
  - **Live Market Rates (`Medium`):** Watchlist rates (`GOLD`, `SILVER`, `USDINR`, `EURINR`, `GBPINR`, `AEDINR`, `SGDINR`, `JPYINR`) pulled from local cache with % delta.
  - **Recent Transactions (`Large`):** Displays the latest entries with quick-add access.
  - **Windows System Tray Quick-Add:** Live balance tooltip and instant taskbar shortcuts for adding expenses/income, transfers, markets, analytics, and the calculator.
- **In-App Widget Settings:** Toggle auto-sync, manually trigger refreshes with last-synced timestamps, and select up to 4 market symbols under **Settings → Widgets & Quick Access**.
- **Smart Analytics & Budgeting:** Monthly summaries, category breakdowns, and budget alerts.
- **Bank Statement Import:** Import transactions from **PDF** and **Excel** bank statements.
- **Smart Calculator & Market Watch:** Built-in calculator and local-cached market rate tracking (SQLite & `CurrencyExchangeService`).
- **SMS / Notification Auto-Detect (Android only):** Automatic transaction parsing on Android. *(Not available on iOS due to OS-level privacy restrictions.)*
- **Admin Web Console:** Separate `admin_app/` deployed on Vercel.

---

## Downloads (`v1.0.0`)

| Platform | File | Architecture | Notes |
| :--- | :--- | :--- | :--- |
| **Android** | `MyMoney-Android-release.apk` | Universal | Download and open to install (enable *Install unknown apps* if prompted). |
| **macOS (Apple Silicon)** | `MyMoney-macOS-AppleSilicon-arm64-release.zip` | `arm64` (M1–M5) | Extract and drag `mymoney.app` into `/Applications`. |
| **macOS (Intel)** | `MyMoney-macOS-Intel-x64-release.zip` | `x86_64` | Extract and drag `mymoney.app` into `/Applications`. |
| **Windows (64-bit)** | `MyMoney-Windows-x64-release.zip` | `x64` | Extract the full archive and run `mymoney.exe`. |
| **Windows (ARM64)** | `MyMoney-Windows-arm64-release.zip` | `arm64` | Built for Windows on ARM devices. *(Flutter does not support 32-bit `x86` Windows.)* |
| **Web (Static)** | `MyMoney-Web-release.zip` | Browser | Pre-built bundle configured with `--base-href /MyMoney/`. |
| **iOS** | Source build via Xcode | `arm64` | Open `ios/Runner.xcworkspace`, attach the `MyMoneyWidgets` target, and sign with your Apple Developer Team. |

> **Live Web App:** [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/)

---

## Widget Deep Links

All native widgets and the Windows system tray support direct navigation into the app:

- `mymoney://add?type=expense` — Quick-add expense
- `mymoney://add?type=income` — Quick-add income
- `mymoney://add?type=transfer` — Transfer funds
- `mymoney://markets` — Live Market Rates
- `mymoney://analytics` — Analytics & Summary
- `mymoney://calculator` — Smart Calculator

---

## Tech Stack

- **Frontend:** Flutter (Android, iOS, macOS, Windows, Web)
- **Backend & Sync:** Supabase (Auth & Database)
- **Widgets & Desktop Integration:**
  - `home_widget` (`^0.11.0`) for Android & iOS/macOS WidgetKit data sharing
  - Android native `AppWidgetProvider`s & XML layouts (`#064635` Deep Emerald theme)
  - SwiftUI `WidgetKit` extensions (`MyMoneyWidgets`) for iOS & macOS via App Group `group.com.mymoney.widgets`
  - `tray_manager` (`^0.9.2`) & `window_manager` (`^0.7.2`) for Windows System Tray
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
│   ├── screens/
│   │   ├── more_screen.dart
│   │   └── widget_settings_screen.dart
│   └── services/
│       ├── widget_sync_service.dart
│       └── windows_tray_service.dart
├── android/app/src/main/
│   ├── kotlin/com/example/mymoney/      # AppWidgetProviders & helpers
│   └── res/                             # Emerald widget layouts & metadata
├── ios/MyMoneyWidgets/                  # SwiftUI WidgetKit extension files
├── macos/MyMoneyWidgets/                # macOS WidgetKit extension files
├── windows/                             # Windows runner & CMakeLists.txt
├── admin_app/                           # Vercel-deployed Admin Web Console
├── test/
│   └── widget_sync_service_test.dart
└── .github/workflows/
    ├── build-windows.yml                # Multi-arch x64 / arm64 matrix
    └── deploy-web.yml                   # GitHub Pages Web deployment
```

---

## Disclaimer

MyMoney is for educational, personal tracking, and informational purposes only. It is not financial or investment advice and is not SEBI-registered. Always verify live market rates, card terms, and offer eligibility directly with official providers.
