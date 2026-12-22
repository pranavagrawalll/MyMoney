# MyMoney

<p align="center">
  <strong>Cross-platform personal finance & market-tracking app built with Flutter and Supabase.</strong><br/>
  Deep Emerald (<code>#064635</code>) identity • Clean native performance • Zero ads & zero bloat
</p>

<p align="center">
  <a href="https://pranavagrawalll.github.io/MyMoney/">🌐 Live Web App</a> •
  <a href="https://github.com/pranavagrawalll/MyMoney/releases/tag/v1.0.0">📦 Download v1.0.0</a>
</p>

---

## ✨ Key Features

- **Multi-Account Tracking & Cloud Sync:** Real-time sync across Android, iOS, macOS, Windows, and Web powered by **Supabase** (Auth & PostgreSQL).
- **Home Screen & Desktop Widgets:**
  - **Quick-Add & Balance:** Total balance with 1-tap `+ Expense`, `+ Income`, and `Calculator` deep-link actions.
  - **Monthly Summary & Mini Graph:** Income vs Expense vs Net Savings with a 7-day emerald bar chart.
  - **Live Market Rates:** Watchlist rates (`GOLD`, `SILVER`, `USDINR`, `EURINR`, etc.) pulled from local cache with % delta.
  - **Recent Transactions:** Latest entries right on your home screen.
  - **Windows System Tray Quick-Add:** Live balance tooltip and instant taskbar shortcuts to add transactions, view analytics, or jump to markets.
- **Smart Analytics & Budgeting:** Monthly summaries, category breakdowns, and budget alerts.
- **Bank Statement Import:** Import transactions from **PDF** and **Excel** bank statements.
- **Smart Calculator & Market Watch:** Built-in calculator and local-cached market rate tracking.
- **SMS / Notification Auto-Detect (Android only):** Automatic transaction parsing on Android. *(Not available on iOS due to OS-level privacy restrictions.)*
- **Admin Web Console:** Separate `admin_app/` deployed on Vercel.

---

## 📥 Downloads (`v1.0.0`)

| Platform | File | Architecture | Notes |
| :--- | :--- | :--- | :--- |
| **Android** | `MyMoney-Android-release.apk` | Universal | Download and open to install (enable *Install unknown apps* if prompted). |
| **macOS (Apple Silicon)** | `MyMoney-macOS-AppleSilicon-arm64-release.zip` | `arm64` (M1–M5) | Extract and drag `mymoney.app` into `/Applications`. |
| **macOS (Intel)** | `MyMoney-macOS-Intel-x64-release.zip` | `x86_64` | Extract and drag `mymoney.app` into `/Applications`. |
| **Windows (64-bit)** | `MyMoney-Windows-x64-release.zip` | `x64` | Extract the full folder and run `mymoney.exe`. |
| **Windows (ARM64)** | `MyMoney-Windows-arm64-release.zip` | `arm64` | Built for Windows on ARM devices. *(Note: Flutter does not support 32-bit `x86` Windows.)* |
| **Web (Static)** | `MyMoney-Web-release.zip` | Browser | Pre-built bundle configured with `--base-href /MyMoney/`. |
| **iOS** | Source build via Xcode | `arm64` | Open `ios/Runner.xcworkspace`, attach the `MyMoneyWidgets` target, and sign with your Apple Developer Team. |

> **Live Web App:** [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/)

---

## 🔗 Widget Deep Links

All native widgets and the Windows system tray support direct navigation:

- `mymoney://add?type=expense` — Quick-add expense
- `mymoney://add?type=income` — Quick-add income
- `mymoney://add?type=transfer` — Transfer funds
- `mymoney://markets` — Live Market Rates
- `mymoney://analytics` — Analytics & Summary
- `mymoney://calculator` — Smart Calculator

---

## 🛠️ Tech Stack

- **Frontend:** Flutter (Android, iOS, macOS, Windows, Web)
- **Backend & Sync:** Supabase (Auth, Database)
- **Widgets & Desktop Integration:** `home_widget`, Android `AppWidgetProvider`, SwiftUI `WidgetKit` (iOS & macOS), `tray_manager` & `window_manager` (Windows)
- **CI/CD:** GitHub Actions (automated multi-arch Windows matrix & GitHub Pages Web deployment)
- **Admin Console:** Separate `admin_app/` hosted on Vercel

---

## 🚀 Building from Source

```bash
git clone [https://github.com/pranavagrawalll/MyMoney.git](https://github.com/pranavagrawalll/MyMoney.git)
cd MyMoney
flutter pub get
flutter run
