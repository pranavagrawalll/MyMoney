# MyMoney

**A local-first personal finance suite built with Flutter & Supabase** — featuring live commodity markets (Gold, Silver & Copper), a streaming Gemini-powered AI finance assistant, a smart allocation planner, curated card & student offers with step-by-step redemption guides, and optional biometric app lock across **Web**, **Android**, and **macOS**.

<p>
  <a href="https://flutter.dev/"><img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://supabase.com/"><img src="https://img.shields.io/badge/Supabase-Auth%20%7C%20Postgres%20%7C%20Edge-3FCF8E?logo=supabase&logoColor=white" alt="Supabase" /></a>
  <img src="https://img.shields.io/badge/Platforms-Web%20%7C%20Android%20%7C%20macOS-064635" alt="Platforms" />
  <a href="https://pranavagrawalll.github.io/MyMoney/"><img src="https://img.shields.io/badge/Live%20Demo-GitHub%20Pages-064635?logo=githubpages&logoColor=white" alt="Live Demo" /></a>
  <a href="https://github.com/pranavagrawalll/MyMoney/releases/latest"><img src="https://img.shields.io/github/v/release/pranavagrawalll/MyMoney?color=064635&label=Release" alt="Latest Release" /></a>
</p>

---

## Live App & Downloads

- **Web App (Live):** [https://pranavagrawalll.github.io/MyMoney/](https://pranavagrawalll.github.io/MyMoney/)
- **Latest Releases (Android APK, macOS `.zip`, Web bundle):** [https://github.com/pranavagrawalll/MyMoney/releases/latest](https://github.com/pranavagrawalll/MyMoney/releases/latest)

| Platform | Artifact | Install Tip |
| :--- | :--- | :--- |
| **Android** | `MyMoney-Android-release.apk` | Download and install (enable *Install unknown apps* if prompted). |
| **macOS** | `MyMoney-macOS-release.zip` | Extract `mymoney.app` and move it to `/Applications`. |
| **Web** | `MyMoney-Web-release.zip` | Static release bundle configured with `--base-href /MyMoney/`. |

---

## Key Features

### Smart Dashboard & Tracking
- **Account-Isolated Ledger:** Manage Cash, Card, and UPI balances separately from investment holdings. Total Balance tracks liquid accounts only (`Cash + Card + UPI`).
- **Logging Streak & Momentum:** Home streak pill and summary sheet tracking daily non-transfer activity—including **investment buy/sell transactions**, expenses, income, and emergency entries—using local calendar dates.
- **Bulk Selection & Recovery:** Smart **Select / Deselect All** controls, Undo Delete toast, and a dedicated **Trash** screen for restoring deleted records.
- **Budgets, Refunds & Autopay:** Category budgets with alerts, a **Refund & Reference Interest Tracker**, **Autopay Reminders**, **Emergency Transactions** (excluded from standard budgets), and bank statement import (PDF/Excel/CSV).

### Investments & Market Watch
- **Portfolio Tracking:** Separate buy/sell investment ledger with average cost basis, holding quantities, and over-sell protection.
- **Live Commodity Benchmarks:** Gold 24K & Silver rates, Physical Copper Benchmark (`HG=F` / LME fallback), and Copper & Scrap Market data via CORS-safe public sources.
- **Interactive Performance Charts:** Indexed comparison charts with toggleable series, zoom/pan controls, and crisp Light/Dark palettes.

### AI & Smart Planning
- **Streaming AI Finance Assistant:** Real-time Server-Sent Events (SSE) chat powered by the Gemini API via a Supabase Edge Function, with automatic local fallback analysis when offline or unconfigured.
- **Smart Allocation Planner:** Interactive planner supporting any amount from **₹1+** with proportional splits and custom horizons across **Days / Weeks / Months / Years**.
- **Enriched Grow Money Cards:** Personalized asset cards surfacing your existing holdings alongside saved benchmark rates and clear next steps.

### Offers & Finance News
- **Card Offers & Points Optimizer:** Check card perks, lounge rules, fee waivers, and illustrative reward point redemption values for popular Indian cards—plus tappable **How to Avail** guides on every offer, milestone, and redemption row.
- **Student Offers Catalog:** **79** curated, offline-ready student offers with live search, category filtering, and step-by-step **How to Avail** bottom sheets (eligibility, redemption steps, tips/caveats, and direct official links).
- **Finance News Feed:** Clean, optional news tab configurable from settings.

### Security & Multi-Platform UX
- **Passkey / Biometric App Lock:** Optional device-level authentication (`local_auth`) with password fallback and automatic lock on backgrounding.
- **Auth & Optional Verification:** Supabase Auth with 6-digit email OTP verification, optional TOTP authenticator app (MFA), and optional reverse WhatsApp verification.
- **Responsive Design:** Switches cleanly between a collapsible desktop sidebar (`>= 900px`) and a compact 5-tab mobile `NavigationBar` (`Home`, `Transactions`, `Analysis`, `Investment`, `More`) on phones and narrow web viewports (`< 900px`).
- **Themes & Motion:** Emerald Green (`#064635`) Light Mode default, Dark Mode support, switchable dashboard layouts, and reduced-motion-safe animations (`disableAnimations`).

---

## Tech Stack

- **Frontend:** Flutter (Dart SDK `^3.14.0`), `material_ui`, targeting **Web**, **Android**, and **macOS**
- **Local Storage:** SQLite (`sqflite`, `sqflite_common_ffi`, `sqflite_common_ffi_web`), `shared_preferences`, `flutter_secure_storage`
- **Backend & Cloud Sync:** Supabase (Auth, Postgres with Row Level Security, Realtime, Edge Functions)
- **AI & Market Services:** Gemini API (server-side Edge Function with streaming SSE), public market/commodity APIs via CORS-safe `market-proxy`
- **CI/CD & Hosting:** GitHub Actions & GitHub Pages (`deploy-web.yml`)

---

## Local Development & Setup

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (with Dart `^3.14.0`)
- [Supabase CLI](https://supabase.com/docs/guides/cli) (optional, only if deploying Edge Functions or migrations)
- Android Studio / Xcode (for native Android or macOS builds)

### Quick Start

```bash
# 1. Install dependencies
flutter pub get

# 2. Run locally (uses configured public Supabase URL/key or pass Dart defines)
flutter run

# 3. Run static analysis & tests
flutter analyze
flutter test
```

### Build Release Artifacts

```bash
# Web (configured for GitHub Pages)
flutter build web --release --base-href /MyMoney/

# Android APK
flutter build apk --release

# macOS Desktop App
flutter build macos --release
```

### Environment Variables & Secrets (Placeholders Only)

Copy `.env.example` to an untracked `.env` file for local configuration. Never commit real credentials or put server-side API keys into Flutter client code.

| Variable | Scope | Purpose |
| :--- | :--- | :--- |
| `SUPABASE_URL` | Client (`--dart-define`) | Public Supabase project URL |
| `SUPABASE_ANON_KEY` | Client (`--dart-define`) | Public publishable/anon key (protected by RLS) |
| `WHATSAPP_BUSINESS_NUMBER` | Client (`--dart-define`, optional) | Public destination number for reverse WhatsApp verification |
| `GEMINI_API_KEY` | Supabase Edge Function secret | Server-side key for `ai-finance-assistant` (and optional `GEMINI_MODEL`) |
| `META_APP_SECRET` / `WHATSAPP_VERIFY_TOKEN` / `TWILIO_AUTH_TOKEN` | Supabase Edge Function secret (optional) | Webhook verification for `whatsapp-reverse-otp` |

#### Deploying Public Edge Functions (Optional)

```bash
supabase functions deploy ai-finance-assistant
supabase functions deploy card-offers-assistant
supabase functions deploy market-proxy --no-verify-jwt
supabase functions deploy news-proxy --no-verify-jwt
supabase functions deploy notify-feedback
supabase functions deploy whatsapp-reverse-otp --no-verify-jwt
```

---

## Security & Privacy

- All user tables are protected by Supabase **Row Level Security (RLS)** so authenticated users can only access their own records.
- Server-side credentials (Gemini API key, SMTP credentials, webhook signing tokens) live exclusively in **Supabase Edge Function secrets**—never in client source, `.env.example`, or GitHub Pages bundles.
- `.env*` (except `.env.example`), local SQLite databases, backups, and release binary folders are ignored in `.gitignore`.
- When using the AI assistant, a compact financial summary and your question are sent through the authenticated Edge Function to generate tailored insights.

---

## Disclaimer & License

> **Disclaimer:** MyMoney is provided for **educational, personal tracking, and informational purposes only**. It does **not** constitute financial, tax, legal, or investment advice, and is **not** a SEBI-registered advisory service. Market quotes, reward point valuations, and AI-generated insights are illustrative and may vary from official sources. Always verify rates, terms, and offers directly with your issuing bank, broker, or official provider before transacting.

**License:** Private / All Rights Reserved unless otherwise specified by the repository owner.
