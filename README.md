# MyMoney

**A local-first personal finance suite built with Flutter & Supabase** — track expenses, investments, and live commodity markets (Gold, Silver & Copper) alongside a streaming Gemini-powered AI finance assistant, smart allocation planner, curated card & student offers with step-by-step redemption guides, and optional biometric app lock across **Web**, **Android**, and **macOS**.

<p>
  <a href="https://flutter.dev/"><img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://supabase.com/"><img src="https://img.shields.io/badge/Supabase-Auth%20%7C%20Postgres%20%7C%20Edge-3FCF8E?logo=supabase&logoColor=white" alt="Supabase" /></a>
  <img src="https://img.shields.io/badge/Platforms-Web%20%7C%20Android%20%7C%20macOS-064635" alt="Platforms" />
  <a href="https://pranavagrawalll.github.io/MyMoney/"><img src="https://img.shields.io/badge/Live%20Demo-GitHub%20Pages-064635?logo=githubpages&logoColor=white" alt="Live Demo" /></a>
  <a href="https://github.com/pranavagrawalll/MyMoney/releases/latest"><img src="https://img.shields.io/github/v/release/pranavagrawalll/MyMoney?color=064635&label=Release" alt="Latest Release" /></a>
</p>

---

## Live App & Downloads

* **Web App (Live):** [Open MyMoney Web](https://pranavagrawalll.github.io/MyMoney/)
* **Standalone Builds:** [Download Latest Release](https://github.com/pranavagrawalll/MyMoney/releases/latest)

| Platform | Artifact | Install Tip |
| :--- | :--- | :--- |
| **Android** | `MyMoney-Android-release.apk` | Download and install (enable *Install unknown apps* if prompted). |
| **macOS** | `MyMoney-macOS-release.zip` | Extract `mymoney.app` and move it to `/Applications`. |
| **Web** | `MyMoney-Web-release.zip` | Static release bundle configured for GitHub Pages (`/MyMoney/`). |

---

## Key Features

### Smart Dashboard & Daily Control
* **Account-Isolated Ledger:** Manage Cash, Card, and UPI balances separately from investment holdings. Total Balance tracks liquid accounts only (`Cash + Card + UPI`).
* **Logging Streak & Momentum:** Home streak pill and summary sheet tracking daily non-transfer activity—including **investment buy/sell transactions**, expenses, income, and emergency entries—using local calendar dates.
* **Bulk Selection & Recovery:** Calendar browsing, instant search, smart **Select / Deselect All** controls, Undo Delete toast, and a dedicated **Trash & Recovery** screen.
* **Budgets, Refunds & Autopay:** Category budgets with alerts, a **Refund & Reference Interest Tracker**, **Autopay Reminders**, **Emergency Transactions** (excluded from standard budgets), and bank statement import (PDF/Excel/CSV).

### Investments & Market Watch
* **Portfolio Tracking:** Separate buy/sell investment ledger with average cost basis, holding quantities, and over-sell protection.
* **Live Commodity Benchmarks:** Indian **Gold 24K & Silver** buy/sell rates, **Physical Copper Benchmark** (`HG=F` / LME fallback), and city-wise **Copper & Scrap Market** rates via CORS-safe public sources.
* **Interactive Performance Charts:** Indexed comparison charts (`Gold vs Silver vs Copper`) with toggleable series, zoom/pan controls, and crisp Light/Dark palettes.

### AI Assistant & Smart Planning
* **Real-Time Streaming AI Finance Assistant:** Conversational, markdown-formatted insights powered by Google Gemini via server-side SSE streaming, with automatic local fallback analysis when offline or unconfigured.
* **Smart Allocation Planner:** Interactive planner supporting **any amount from ₹1 upward** with proportional splits and custom horizons across **Days / Weeks / Months / Years**.
* **Enriched Grow Money Cards:** Personalized educational asset cards connecting your recorded holdings, latest benchmark rates, and monthly surplus context.

### Offers & Finance News
* **Card Offers & Points Optimizer:** Explore credit/debit card perks, airport lounge access rules, fee waivers, and reward point redemption strategies—with tappable **How to Avail** guides on every offer, milestone, and redemption row.
* **Student Offers Directory:** **79 curated, offline-ready student offers across 12 categories** with live search, category filter chips, and step-by-step **How to Avail** sheets (eligibility, redemption steps, tips/caveats, and official links).
* **Finance News Feed:** Clean, optional news tab configurable from settings.

### Security & Multi-Platform UX
* **Passkey / Biometric App Lock:** Optional, toggleable device-level lock (`local_auth`: Fingerprint, Face ID / Touch ID, or device lock screen) with password fallback and automatic lock on backgrounding.
* **Auth & Verification:** Protected authentication with 6-digit email OTP verification, optional TOTP authenticator app (MFA), and optional WhatsApp verification.
* **Responsive Design:** Switches cleanly between a collapsible desktop sidebar (`>= 900px`) and a compact 5-tab mobile `NavigationBar` (`Home`, `Transactions`, `Analysis`, `Investment`, `More`) on phones and narrow web viewports (`< 900px`).
* **Themes & Motion:** Emerald Green (`#064635`) Light Mode default, Dark Mode support, switchable dashboard layouts, and reduced-motion-safe animations (`disableAnimations`).

---

## Tech Stack

* **Frontend:** Flutter (Dart SDK `^3.14.0`), `material_ui`, targeting **Web**, **Android**, and **macOS**
* **Local Storage:** SQLite (`sqflite`, `sqflite_common_ffi`, `sqflite_common_ffi_web`), `shared_preferences`, `flutter_secure_storage`
* **Backend & Cloud Sync:** Supabase (PostgreSQL, Auth, Row Level Security, Realtime, Edge Functions)
* **AI & Market Services:** Google Gemini API (server-side Edge Function with streaming SSE) & public market/commodity APIs
* **CI/CD & Hosting:** GitHub Actions, GitHub Pages & GitHub Releases

---

## Security & Privacy

* All user tables are protected by Supabase **Row Level Security (RLS)** so authenticated users can only access their own records.
* Server-side credentials live exclusively in **Supabase Edge Function secrets**—never in client source or GitHub Pages bundles.
* When using the AI assistant, a compact financial summary and your question are sent through the authenticated Edge Function to generate tailored insights.

---

## Disclaimer & License

> **Disclaimer:** MyMoney is provided for **educational, personal tracking, and informational purposes only**. It does **not** constitute financial, tax, legal, or investment advice, and is **not** a SEBI-registered advisory service. Market quotes, card/student offers, reward point valuations, and AI-generated insights are illustrative and may vary from official sources. Always verify rates, terms, and offers directly with your issuing bank, broker, or official provider before transacting.

**License:** Private / All Rights Reserved unless otherwise specified by the repository owner.
