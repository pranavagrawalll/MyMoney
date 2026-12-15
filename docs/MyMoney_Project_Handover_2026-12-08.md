# MyMoney / My Money — Complete Project Handover

**Project status date:** 8 December 2026  
**Document purpose:** Portable context pack for continuing development in a new ChatGPT conversation  
**Primary implementation:** Flutter / Dart  
**Current internal project identity:** `mymoney`  
**Preferred user-facing name:** **My Money** (retain `mymoney` internally)

> **Status legend**  
> **Code observed** = supported by a source file found in the saved project Library. It is evidence of code in a saved snapshot, not proof that the current local build runs or that the feature is production-ready.  
> **Confirmed requirement** = a decision or desired behaviour recorded in project history/memory.  
> **Needs verification** = the evidence is partial, snapshots differ, or the feature must be tested in the current working tree.  
> **Planned** = part of the product scope, but no reliable implementation evidence was found.

---

## 1. Executive project summary

MyMoney is intended to be a privacy-conscious, cross-platform personal money and investment tracker. It should record money the user owns, receives, spends, transfers and invests. It is not meant to be a bank, broker, payment processor or paid market-data service. The financial ledger is the source of truth; dashboards, budgets, graphs and market valuations should be derived from it.

The project began as a Flutter application with a local SQLite database and is being expanded toward a shared-account product across:

- **macOS:** downloadable desktop application for the user's macOS device.
- **Android:** app for the user's Android device, including a future notification-assisted transaction-capture workflow.
- **Web:** professional website/application using the same account and synced data as the apps.
- **Later:** Windows and iOS, after the Mac/Android/Web scope is stable.

The current saved source material is a **local-first Flutter foundation**, not evidence of a completed cloud-connected cross-platform product. A database table named `sync_queue` exists, but the accessible source set did not establish a finished authentication service, remote database, sync engine, device-management service or production website.

### Non-negotiable accounting rule

**Total Balance = Cash + Card + UPI only.** Investment holdings are tracked separately and must never be added to Total Balance. A BUY reduces available money in the selected account and is treated as an investment expense in appropriate expense views. The acquired holding is an asset tracked separately. Do not count the invested principal as savings or add it back to available money. A SELL credits the selected money account with sale proceeds and reduces the holding.

This rule takes precedence over any older or ambiguous display calculation.

---

## 2. What was examined and confidence limits

This report consolidates saved project decisions, user requirements preserved in memory, recent project conversation context and source files found in the ChatGPT Library. Relevant stored source artifacts include `main.dart`, `main_calendar_fixed.dart`, `app_database.dart`, account/transaction/budget/investment repositories, budget alert code, Trash service/screens, investment screens, market price services, price refresh managers, historical-price code, Copper/Scrap UI/service code, Android manifest, Flutter build-environment files and tests.

The most useful source snapshots were dated **30 November–3 December 2026**. The Library also contains multiple revisions of some files. The exact current Git branch, current Mac working-tree state and live database contents were not accessible from this chat. No build log or terminal transcript proving a successful latest build/test run was available. Therefore:

1. A file being present proves that a code snapshot was saved, not that it is the version currently installed on the Mac.
2. A test file proves that a test was written, not that the test passed.
3. Requirements stored in memory are not automatically implemented.
4. Before editing, compare the live repository with the source snapshots listed in Section 17. Do not blindly overwrite newer files with older Library copies.

---

## 3. Product goals and scope

### 3.1 Core goals

- Record personal income, expenses, transfers and investments accurately.
- Maintain balances for Cash, Card and UPI.
- Show clear transaction history, date-based activity and useful analysis.
- Support budgets, warnings, emergency transactions and recoverable deletion.
- Track investment quantities, cost basis, holdings and supported market valuations independently of available cash.
- Work offline for core bookkeeping, with market updates requiring internet access.
- Eventually sync one account across Mac, Android and Web.
- Keep the UI professional, readable, customizable and uncluttered.
- Avoid paid APIs, subscriptions, API credits or paid fallbacks for market data.

### 3.2 Product boundaries

MyMoney should not silently move money, initiate a payment, trade an investment, or access bank credentials. Automatic transaction detection should only propose a transaction based on an eligible notification; the user should confirm/correct it before it is saved. Market values are informational and should show source/freshness rather than imply guaranteed executable prices.

### 3.3 Current vs later platform scope

| Platform | Scope | Evidence / status |
|---|---|---|
| macOS | First desktop target; downloadable app | Flutter macOS build environment is present in saved artifacts; release packaging still needs verification |
| Android | First mobile target; Android device | Android manifest and Flutter environment exist; notification permission is declared; notification parsing workflow is planned |
| Web | Shared account and database experience | Planned; no completed web/cloud implementation verified |
| Windows | Later expansion | Planned after current scope |
| iOS | Later expansion | Planned after current scope |

---

## 4. Development timeline reconstructed from saved artifacts

This is a reconstruction from available artifact timestamps, not a complete Git commit history.

### 30 November 2026 — local Flutter foundation

- SQLite database source `app_database.dart` saved; it defines database `mymoney.db`, schema version 8 and upgrade migrations through version 8.
- Account, transaction, budget and investment repositories/models were saved.
- Main application `main.dart` saved with a dashboard, theme controller, account balances and navigation.
- Investment screen and Market Watch screen/widget snapshots saved.
- `widget_test.dart`, `transaction_repository_test.dart` and `app_database_test.dart` were saved.
- `AndroidManifest.xml` declares Internet and Android 13+ notification permissions. Its app label is currently `mymoney`, not the preferred display text `My Money`.
- Flutter environment export points to `/Users/localuser/Developer/mymoney`, Flutter root `/opt/homebrew/share/flutter`, Flutter 3.50.1 stable and Dart 3.14.0; build name 1.0.0, build number 1.

### 2 December 2026 — investment and market revisions

- Investment repository revision saved with an atomic BUY/SELL design: BUY deducts from the selected account; SELL credits proceeds; a SELL cannot exceed the available holding.
- Market-price-service revisions continue to use the public OroPocket prices endpoint for indicative Indian gold/silver BUY/SELL prices.
- Multiple investment market-watch, historical-price and investment-screen revisions were saved.
- Main application copies dated 2 December contain budget warnings and multi-select transaction deletion flows.

### 3 December 2026 — Calendar resilience and Copper/Scrap work

- `main_calendar_fixed.dart` saved. Its finance-loading logic deliberately isolates investment activity/holding failures so they do not prevent the ordinary transaction list or Calendar from rendering.
- Several Copper/Scrap UI revisions were saved (including a `fixed` copy and a later `copper_scrap_market_section.dart`).
- `copper_scrap_market_service.dart` saved, using published National Recycling scrap-rate pages and explicit source/date parsing rather than inventing prices or converting futures into physical rates.
- A Market Watch snapshot dated 3 December includes Indian gold/silver and the historical-price section.

### 8 December 2026 — handover baseline

This report records the known requirements, code evidence, unresolved decisions and next steps so work can continue in a new conversation without reconstructing the project history.

---

## 5. Application structure and current navigation

### 5.1 Main navigation observed in `main_calendar_fixed.dart`

The saved desktop/mobile navigation has **eight** destinations:

1. Home
2. Transactions
3. Analysis
4. Calendar
5. Emergency
6. Investment
7. Market Watch
8. More

Desktop uses a resizable side navigation; narrower layouts use a bottom `NavigationBar`. The main content is constrained to a maximum width of approximately 1100 px. Sidebar width is stored in SharedPreferences and clamped between 170 and 340 px; the default is 205 px.

### 5.2 Navigation mismatch to resolve

The product requirement is a minimal navigation with roughly **five primary sections**, merging secondary functions instead of expanding the navigation. Later investment decisions also place Market Watch **inside Investment**, not as a separate main destination. Thus the current saved eight-item navigation is a known design mismatch, not the final desired structure.

A sensible consolidation proposal (confirm against the actual UI before changing) is:

- Home
- Transactions (Income, Expenses and Transfers accessible inside)
- Analysis (with Calendar as a view/subsection, or Calendar within Analysis)
- Investment (holdings, BUY/SELL, Market Watch and investment history)
- More (Emergency, Budgets, Trash, Settings, Feedback/About)

Keep Emergency easily reachable from Home/Transactions as a quick action even if it is not a top-level tab. Avoid removing functionality simply to hit five tabs.

---

## 6. Accounting model and invariants

### 6.1 Money accounts

The core account types are:

- **Cash**
- **Card** (includes debit/credit card/bank-linked money as per the UI mapping)
- **UPI** (with requested provider subcategories: PhonePe, Google Pay/GPay, FamPay and Others)

The saved main screen creates default Cash, Card and UPI accounts when the database is fresh and attempts to preserve legacy/local accounts by adding any missing defaults. Payment methods are mapped to account types: Cash → Cash; Debit/Credit Card → Card; other methods → UPI. Provider-level UPI classification should be verified and improved so it does not collapse all UPI sources into an indistinguishable entry.

### 6.2 Total Balance

```text
Total Balance = Cash balance + Card balance + UPI balance
```

The saved main screen explicitly implements this formula. Investment holdings, unrealized profit/loss and market prices are excluded.

### 6.3 Transaction effects

- Income increases the selected account.
- Expense decreases the selected account.
- Transfer decreases the source account and increases the destination account by the same amount; it is not income or expense and should not change combined Total Balance.
- Emergency expense decreases the selected account, remains in transaction history and has a required reason, but is excluded from normal budget usage.
- Investment BUY decreases the selected account and increases the holding ledger.
- Investment SELL increases the selected account and reduces available holding quantity.

### 6.4 Investment accounting separation

Investment assets are a separate ledger. The saved database has `investment_transactions`, `investment_price_cache` and `investment_price_history` tables. The investment repository snapshot states that BUY and SELL are committed atomically with the linked account balance. It calculates holdings from active ledger entries and prevents selling more units than are available.

The main screen also merges investment activity into a unified display model for calendar/transaction activity and marks those rows as investment entries. **Verify** that the latest analysis and expense reports show BUY amounts as investment expenses without counting the same BUY twice (once from finance transactions and again from investment ledger activity). Do not create duplicate financial ledger records merely to make the display work.

### 6.5 Required accounting tests

Test balance invariants, not only screens:

- Add/edit/delete/restore income and expense.
- Change an existing transaction's account, amount or income/expense classification and verify both old and new account balances.
- Transfer in both directions and ensure combined Total Balance remains unchanged.
- BUY reduces available balance exactly once and adds the correct holding quantity/cost.
- SELL credits proceeds, reduces quantity and refuses over-selling.
- Deleted/restored investment rows reverse/reapply effects correctly.
- Emergency activity changes account balance but never increases budget usage.
- Market refresh changes valuation only, never account balances.

---

## 7. Feature inventory — current evidence and target behaviour

### 7.1 Home dashboard

**Code observed:** Home/overview screen, account balances, monthly income/expense values, total balance, current budget overview, budget-warning UI, theme-aware palette and saved sidebar width.

**Confirmed target:** clean overview, meaningful financial summary, quick add actions, customizable/rearrangeable dashboard widgets and charts, customizable card/chart/background colours, responsive layout and readable contrast. Support custom home-screen widgets for charts and analysis where the platform permits.

**Needs verification/planning:** drag-and-drop widget rearrangement, persistent widget layout, platform home-screen widgets (Android/macOS), complete dashboard personalization and any cross-device layout sync.

### 7.2 Transactions

**Code observed:** transaction repository supports add, read, update, soft-delete, restore, bulk soft-delete and permanent deletion. The repository uses database transactions to keep a finance transaction and account balance changes atomic. The main-screen snapshots show transaction date-range filtering, income/expense/emergency/investment filters, transaction time labels and multi-select deletion. Transaction rows distinguish emergency and investment activity.

**Confirmed target:** date-wise grouping; show time when possible; search/filter by amount, category, date and description; from-date/to-date filters; popup/modal filters; manual edit/delete; quick add; robust refresh after restore; support Income, Expenses and Transfers.

**Needs verification:** search coverage by all requested fields, transfer CRUD UI, category management UX, exact date-wise grouping in every view and whether filter modal matches the latest requested popup design.

### 7.3 Income, Expenses and Transfers

**Code observed:** income/expense ledger and a `transfers` database table. Transaction repository updates account balances atomically. A separate transfer repository/UI was not conclusively identified in the accessible search results.

**Confirmed target:** transfer money between Cash and online/card/UPI accounts without misreporting it as income or expense. Support clear source/destination, amount, date and optional note. Account balances should reconcile after transfer edits/deletes/restores.

**Needs implementation/verification:** complete transfer repository, UI, history, filtering, edit/delete/restore and tests.

### 7.4 Budgets and alerts

**Code observed:** overall and category budgets, start/end dates, budget analytics and soft-delete fields. The budget spend SQL explicitly excludes deleted rows, income rows and emergency transactions. `BudgetAlertService` uses 80% and 100% thresholds, deduplicates alerts using saved preferences and supports Android/macOS notifications. Main-screen code also shows an in-app warning dialog with spent, limit, remaining amount and a View Budget action.

**Confirmed target:** both in-app popup warnings and proper system notifications. Achievement/progress should improve when spending is below budget and decline/turn warning when overspent. Budget and comparison values should appear alongside expenses in relevant analysis views.

**Important control:** Emergency transactions are excluded from normal budget totals/limits. A reason is required and emergency activity has its own analysis. Add anti-abuse review/visibility so Emergency cannot become an easy bypass for ordinary spending.

**Needs verification:** budget progress visual logic, repeat-alert behaviour when a budget period/amount changes, notification permission handling on each target OS and whether notifications are tested on a physical Vivo device.

### 7.5 Emergency Transactions

**Code observed:** a separate Emergency destination, quick-add bottom sheet and an emergency reason that must be non-empty. Transaction repository has a dedicated query for active emergency transactions. Budget SQL excludes `is_emergency = 1`.

**Confirmed target:** separate emergency history, its own graph/analysis and exclusion from standard budgets. Still affect Cash/Card/UPI balance. The reason must be mandatory and visible in review.

**Needs verification:** reason-quality/abuse safeguards, dedicated graph and whether the separate Emergency view supports all expected edit/delete/filter operations.

### 7.6 Calendar

**Code observed:** calendar activity screen and date selection; daily transactions can be shown; time is displayed on transaction tiles. The saved calendar fix isolates investment-loading failures from normal finance loading. Calendar summary includes Income, Expenses, Investment BUY, Investment SELL and net cash movement.

**Confirmed target:** calendar view should be able to switch to **all investments**, with the selected-day indicator representing the amount. Include income/expense/investment activity without confusing it with cash balance.

**Needs verification:** final calendar indicator behaviour, investment-only calendar mode, refresh after restore and date/time correctness across local timezone changes.

### 7.7 Investment portfolio

**Code observed:** investment screen with BUY/SELL, holdings, transaction history, asset types `Gold`, `Silver`, `Stocks`, `Mutual Funds`, quantity/unit, price, selected payment account and notes. Investment repository checks that a SELL does not exceed the active holding. Investment activity and holdings are kept separate from the cash balance. The screen calculates current value/P&L only when a supported quote exists; unsupported holdings remain unvalued rather than receiving a made-up value.

**Confirmed target:** portfolio and market data belong under Investment. Add market assets as evidence-backed sources become available. Protect Gold/Silver functionality from regressions while adding Copper/Scrap. BUY is an investment expense, not savings; Investment Assets remain separate from Total Balance.

**Needs verification:** current cost-basis calculation (including partial sells), fees/taxes support, investment edit/delete/restore, and that all reports correctly handle BUY/SELL.

### 7.8 Market Watch and historical analysis

**Code observed:** Indian gold/silver BUY/SELL quotes from a public OroPocket endpoint; cached snapshots; status/freshness labels; manual refresh and auto-refresh settings; historical price infrastructure; historical chart/analysis sections. Stock history code uses Yahoo Finance chart data as an unofficial source and stores daily points in `investment_price_history`.

**Confirmed target:** India and Global market-region choices; market watch under Investment; free data sources only; a unified quota-aware refresh controller; manual and automatic refresh must share the same provider quota; show remaining refresh capacity and next eligible refresh. Auto intervals permitted by provider limits: 3h/6h/12h/24h only when safe; otherwise enforce the provider's stricter limit.

**Current gap:** the saved `InvestmentPriceRefreshManager` is simpler than the target. It has 3h/6h/12h/24h choices and an automatic default of 6h, a 60-second manual cooldown, and 15-minute cooldowns on errors/timeouts. It does not prove a central per-second/minute/hour/day/week/month/year quota manager shared across every API/source.

**Market UI/data requirements:** source, price date, fetch time, stale/delayed/fresh status, units and currency must be visible. Keep saved history when refresh fails. Never invent missing prices. Market price changes must not alter money-account balances.

### 7.9 Copper and Scrap market section

**Code observed:** Copper/Scrap UI and `CopperScrapMarketService` are present in successive revisions. The service reads the published National Recycling scrap-rate pages, looks for a publication date and parses rates per kg. If a publisher lists a range, the code stores its midpoint and preserves the range in source metadata. It marks a quote stale when the publication date is more than two days old. The latest code maps recycler buying prices to the user's SELL-to-recycler reference, not to a BUY quote. It writes price cache and history records.

**Current source constraints:** the service code itself describes coverage as Mumbai, Thane and Navi Mumbai localities, and explicitly says it does not create an All-India or Nashik quote. The current source snapshot does not contain Jalgaon. The UI city picker has a list of Mumbai/Thane/Navi Mumbai locations and an All India option, but the source does not publish a verified All-India rate. The UI currently has categories Copper Scrap, Aluminium Scrap, Brass Scrap, Iron/Steel Scrap and Stainless Steel Scrap; the service parser contains additional material mappings in parts of its implementation. Reconcile the UI category list with actual verified parser outputs.

**Confirmed target rules:**
- Copper is a physical-metal market reference, not a stock price.
- Copper Scrap is a distinct recycler/scrap quote.
- Keep Copper and Scrap separately identified.
- Add history, caching and charts/daily/live views only where data quality supports them.
- Show a city only if a real source covers that city/material. Do not display a city merely because it is in a hard-coded dropdown.
- Include Jalgaon only after a verified usable quote is available there.
- Offer All India only when a genuine national quote exists; otherwise disable/remove it or display clearly that no quote is available.
- If buy/sell sides are not both published, do not fabricate a pair. A single published recycler buying rate can be identified as the user's SELL reference.
- Do not convert MCX futures/stock exchange values into physical metal/scrap prices.

**Next actions:** verify publisher coverage/terms and parser output; make the city list data-driven from verified available service areas; ensure `INDIA:All India` never returns a synthetic copy of local rates; keep stale source dates visible; test empty, stale, range, 429, timeout and malformed-page paths.

### 7.10 Themes and accessibility

**Code observed:** `ThemeController` persists light/dark/system mode, global palette, per-tab overrides, custom presets and active preset in SharedPreferences. Built-in presets include Navy, Emerald, Midnight and Violet. Accent/background/card/chart colours are customizable. Contrast helper functions target 4.5:1 for standard text and 3.0:1 for chart contrast and choose a readable foreground. The theme uses Material 3 and desktop side navigation is resizable.

**Confirmed target:** appearance options should support Light, Dark and System/Both; accent/background/card/chart colour controls; custom presets; a hybrid model where tabs can have different palettes; clean text contrast. Keep appearance customization powerful but not confusing.

### 7.11 More / utility features

**Confirmed target:** budgets, Trash, Settings, feedback/suggestions, educational-purpose disclaimer, developer credit **Sample Member**, exit button, device management and other secondary tools should be placed in a restrained secondary area.

The current saved code has Trash and Budget screens imported and wired; do not assume all planned settings/utility features exist just because the navigation includes More.

---

## 8. Data model and local database

### 8.1 Database baseline

**Code observed:** SQLite database file name `mymoney.db`; `_databaseVersion = 8`; upgrade path contains migrations for earlier schema versions through version 8. The `app_database_test.dart` checks several key tables and account insertion.

### 8.2 Tables observed in `app_database.dart`

| Table | Purpose |
|---|---|
| `accounts` | Cash/Card/UPI account records and available balances; soft delete timestamps |
| `finance_transactions` | Income/expense/emergency transactions, account link, date, description, soft delete, sync status |
| `transfers` | From-account/to-account transfer records, amount/date/description, soft delete and sync status |
| `categories` | Transaction categories, icon/color and soft delete |
| `budgets` | Overall/category budget amounts and date windows |
| `investment_transactions` | BUY/SELL ledger with asset, symbol, purity, account, quantity, unit price, total, currency and date |
| `investment_price_cache` | Latest price per asset/market, source, status and timestamps |
| `investment_price_history` | Append-oriented history with date, market, quote side, unit and granularity |
| `notes` | Notes/reminders and completion status |
| `sync_queue` | Pending entity operations intended for cloud synchronization |
| `app_settings` | Key/value application settings, including Trash retention seed setting |

Indexes exist for transaction date/category/account/deletion/emergency, budgets, accounts, investment transactions/assets/accounts, price cache/history and sync queue creation time.

### 8.3 Data architecture principles

- Repositories should own database mutations; UI widgets should not independently mutate balances.
- Related ledger and balance changes must happen in one SQLite transaction.
- Soft-delete first; permanent deletion only after retention expires or user explicitly chooses it.
- Cache current market prices separately from historical records and the investment ledger.
- Do not let market refresh overwrite or delete investment history.
- `sync_status` and `sync_queue` are useful groundwork, but a cloud sync protocol still needs conflict handling, retries, idempotency, account ownership and server-side authorization.

---

## 9. Errors, fixes and reliability work evidenced in source

The available context does not contain every historic terminal error or stack trace. The following are **specific corrective patterns visible in saved code**, not a claim that every problem in the project has been resolved.

### 9.1 Investment data failing should not blank the Calendar or transaction list

`main_calendar_fixed.dart` comments that finance loading must remain independent of investment activity/holdings. It loads accounts and ordinary transactions, then wraps investment activity and holdings retrieval in separate try/catch blocks, logging investment errors while allowing core finance screens to render. This is the clearest explicitly documented bug fix found in the snapshots.

### 9.2 Prevent transaction/account balance drift

`transaction_repository.dart` uses SQLite transactions for linked record and account-balance updates. Update logic compares old and new signed effects, handles a same-account edit and a changed account, and throws when a linked account is missing. Soft-delete reverses the account effect; restore reapplies it. This avoids updating one side of the ledger without the other.

### 9.3 Protect accounts with history

`account_repository.dart` refuses permanent account deletion when finance transactions or transfers still reference the account. The user must remove/reassign dependent records first. Accounts are soft-deleted and can be restored.

### 9.4 Prevent invalid investment sales and partial commits

`investment_repository` validates asset name/type/unit, positive quantity, non-negative price, finite total and valid BUY/SELL type. SELL validates available quantity. The investment ledger entry and the linked account update are committed atomically. This protects against selling more than owned and avoids ledger/balance partial writes.

### 9.5 Avoid repeated market API hammering

`InvestmentPriceRefreshManager` records refresh attempts, exposes next refresh/cooldown state, blocks a manual refresh during cooldown, and applies a 15-minute cooldown to HTTP 429/5xx, timeout or general refresh errors. Saved prices remain accessible if a fresh fetch fails. The manager also schedules automatic refresh based on its configured interval.

### 9.6 Do not show unverified Copper/Scrap prices

`CopperScrapMarketService` checks a publisher date before saving prices, parses only supported material/rate patterns, validates positive finite prices, and throws when it cannot verify the publication date or no supported rates can be parsed. The UI explicitly says it does not show estimated/futures-derived prices. This is an intentional data-integrity guard.

### 9.7 Widget-test database setup

`widget_test.dart` uses `sqflite_common_ffi`, mocked SharedPreferences and temporarily sets the platform override to macOS while initializing SQLite, then restores it before pumping the widget. This is a test-environment technique; it is not evidence of an app runtime fix by itself.

### 9.8 Items not verified as fixed

- No exact error log was found for a full build failure, Android install failure, macOS signing failure or web compilation failure.
- No successful `flutter analyze`, `flutter test` or release-build output was available.
- No verified test was found for transfer balance reconciliation or end-to-end investment BUY/SELL accounting.
- No verified multi-device sync/authentication test was found.
- No verified physical-device notification parsing test was found.

Do not invent historical error messages. Capture the exact error, affected file/line, root cause, patch and test result when fixing the next issue.

---

## 10. Features confirmed as planned but not proven complete

### 10.1 Unified account and synchronization

- Sign-up, sign-in, login, logout/sign-out and switch user.
- Same user account across macOS, Android and Web, sharing the same underlying cloud dataset.
- Device management page showing active devices and the ability to remotely log out a device.
- Conflict-safe cloud sync, sync status and recovery after offline use.
- Do not assume `sync_queue` means this is finished.

### 10.2 Android transaction detection

- Detect eligible bank/UPI/payment-app notifications, subject to Android permission and source availability.
- Parse amount, merchant/narration, date/time and possible payment account.
- Show a quick confirmation popup asking for category/reason and allowing correction.
- Save only after explicit confirmation; avoid duplicates and false positives.
- Support manual disable, per-app controls and privacy explanation.

### 10.3 Privacy and security

- PIN and/or biometric app lock.
- Encrypted backup/recovery and secure local storage for secrets.
- Remote logout/device revoke once cloud accounts exist.
- Clear privacy controls and educational-use disclaimer.
- Avoid collecting bank credentials or sending notification contents to a third party without explicit consent.

### 10.4 Import/export and document intelligence

- Import options for PDF, Excel and CSV.
- On import, exact action choices: **Auto Feed Transactions / Analyse / Do Nothing**.
- Duplicate choices: **Keep Both / Replace / Skip**, with a small **Do this for all** checkbox.
- Export to PDF and Excel.
- Parse bank statements from PDF/Excel.
- Receipt OCR and attachment support.
- Validate imported rows, preview changes and allow rollback. Keep a clear audit trail.

### 10.5 Backup, restore and recovery

- Backup and restore local/cloud data.
- Encrypted recovery option.
- Audit history and deleted-record recovery.
- Refresh/reload button after restore so the UI reflects restored records.
- Safe migration/version checks before restoring old backups.

### 10.6 Additional personal-finance tools

- Recurring subscriptions/expenses.
- Forecasting.
- Savings goals (while keeping investment principal separate from savings classification).
- Split expenses.
- Refund tracking.
- Transaction attachments.
- Smart categorization and rules.

### 10.7 Analysis and widgets

- Compare days, months, years and custom ranges.
- Graph, table, pie, bar, flow and histogram views.
- Show live expense, budget and comparison together in a relevant analysis view.
- Dedicated Emergency charts/analysis.
- Dashboard widgets that can be customized, recoloured and rearranged.
- Platform home-screen widgets where supported.

---

## 11. Market-data policy and architecture requirements

This is a major subsystem and should be designed centrally rather than adding one timer per widget.

### 11.1 Source policy

- Free APIs/public sources only; no paid plan, credits, key top-up or paid fallback.
- Record the real source and source timestamp.
- Validate schema, currency, unit, market and freshness.
- Preserve last-known-good prices when the provider fails.
- Distinguish fresh, delayed, stale and unavailable values.
- Do not synthesize a missing quote, assume a local city price from a national source, or convert futures into physical/scrap rates.

### 11.2 Unified quota manager — target design

A central API quota service should track each provider's restrictive windows where the provider documents them: per-second, minute, hour, day, week, month and year. Manual and automatic calls must share the same quota ledger. Each request should:

1. Check internet availability and provider/source capability.
2. Check the strictest remaining quota/cooldown window.
3. Calculate the earliest safe next request.
4. Record attempts and successful requests separately.
5. Update remaining count and next eligible time.
6. Respect HTTP 429 and provider retry-after instructions.
7. Back off safely on server errors/timeouts.
8. Avoid duplicate simultaneous requests across screens.
9. Provide a UI label **Refresh Remaining** and show next refresh time.
10. Allow 3h/6h/12h/24h automatic intervals only where the provider quota makes them safe; otherwise disable or lengthen the interval.

The current price manager's interval and cooldown logic is a starting point, not the completed quota manager.

### 11.3 Market groups

- Indian markets and Global markets as region choices.
- India city selection should be automatic where a reliable location permission is available and manually overridable.
- City options must be source-backed; show only cities with verified rates for the relevant asset/material.
- Keep Gold/Silver stable while adding stock, mutual-fund, Copper and Scrap data.
- Copper is physical-metal pricing; Copper Scrap is a recycler/scrap grade market.
- Do not put unsupported asset/city values in a selectable dropdown.

---

## 12. UI/UX and branding requirements

- User-facing name: **My Money** when a platform display-name setting supports it.
- Keep internal Flutter project/package/import/database identifiers as `mymoney` unless a platform requires a display-only change.
- Saved Android manifest currently uses label `mymoney`; update display label later without casually renaming package/database paths.
- Use a clean, professional style, clear text contrast and predictable spacing.
- Keep navigation concise; merge related pages instead of continually adding top-level tabs.
- Investment and Market Watch should be grouped together.
- Make filter screens/modals appear as the requested popup rather than expanding into cluttered permanent panels.
- Show transaction date/time and preserve correct signs (+ income / - expenses) consistently.
- Provide a refresh action after data restore.
- Add an exit button where appropriate for desktop app behaviour.
- Feedback/suggestions and About/Disclaimer should be easy to find without occupying main navigation.
- Disclaimer: MyMoney is for educational/personal tracking purposes and is not a bank, broker or financial adviser.
- Developer credit: **Sample Member**.

---

## 13. Recommended next steps — ordered execution plan

### Phase 0 — establish the actual source of truth

1. Open the live project at `/Users/localuser/Developer/mymoney` and confirm the Git branch/status.
2. Make one clean backup/commit before editing. Avoid generating duplicate timestamped backup files unless a meaningful checkpoint is needed.
3. Compare live `lib/main.dart`, `lib/database/app_database.dart`, models, repositories and services with the saved snapshots listed in Section 17.
4. Confirm which `main.dart` variant is actually active. `main_calendar_fixed.dart` is a saved separate file; do not assume it has replaced `lib/main.dart`.
5. Record Flutter/Dart versions, connected Android device/emulator and macOS target.

### Phase 1 — stabilize and test the local finance core

1. Run `flutter pub get`, `flutter analyze` and `flutter test`; capture complete output.
2. Fix compile/analyzer/test failures before adding features.
3. Review DB version 8 migrations and ensure upgrade from older user databases preserves all rows.
4. Add focused repository tests for all balance rules in Section 6.5, especially transfers and investment BUY/SELL.
5. Ensure emergency spends are excluded from budgets and investment BUY is included as an investment expense exactly once.
6. Test soft-delete/restore/permanent-delete for transactions, accounts and investment activity, including linked-account protection and retention expiry.
7. Verify dashboard/Calendar remain usable when optional investment or market services fail.

### Phase 2 — consolidate the primary navigation and finish existing screens

1. Reduce eight top-level destinations toward the agreed five-section structure.
2. Move Market Watch inside Investment.
3. Keep budget, Trash, settings, feedback, About and utilities in More/secondary flows.
4. Verify Income/Expenses/Transfers entry, editing, date-wise grouping, time labels, search and filter popup.
5. Complete Calendar all-investments mode and amount indicators.
6. Verify emergency history, reason requirement and separate analysis.
7. Check current theme presets, per-tab styling, contrast and sidebar resizing on macOS and Android sizes.

### Phase 3 — finish investment and market-data architecture

1. Confirm correct portfolio holdings/cost basis after multiple buys and partial sells.
2. Keep available balances and investment market values separate.
3. Consolidate provider calls into one quota manager, shared by manual and scheduled refresh.
4. Add explicit source metadata, stale status and last-known-good cache handling to every asset type.
5. Revalidate OroPocket availability/format and Yahoo Finance historical-data limitations before depending on them.
6. Rebuild Copper/Scrap city choices from verified provider coverage; remove unsupported locations and do not offer unsupported All India/Jalgaon rates.
7. Add tests for empty rates, expired publication date, parser failure, 429, 5xx and timeout.

### Phase 4 — import/export, backup and automation

1. Implement PDF/Excel/CSV import preview and the exact three import actions.
2. Add duplicate resolution choices and batch checkbox.
3. Add PDF/Excel exports.
4. Implement bank statement parsing, receipt OCR and optional attachments.
5. Implement encrypted backup/restore and audit/recovery history.
6. Add recurring items, split expenses, refunds, savings goals and forecast features in controlled increments.

### Phase 5 — accounts, security and cross-device sync

1. Choose and document the authentication/cloud architecture before writing UI-only placeholders.
2. Implement secure sign-up/login/logout and account switching.
3. Design server data schema and per-user authorization.
4. Implement offline-first sync queue processing, retries, conflict resolution, idempotency and migrations.
5. Add device list and remote logout/revocation.
6. Add PIN/biometric lock and explain local notification privacy.
7. Test same-account consistency across Mac, Vivo Android and Web.

### Phase 6 — Android notification-assisted capture

1. Build notification permission and per-app controls.
2. Parse only supported transaction notification templates.
3. Show a confirmation/edit popup; do not auto-commit without user confirmation.
4. Add duplicate detection and false-positive handling.
5. Test with real bank/UPI apps on the Android device and document Android OS limitations.

### Phase 7 — package and release

1. Produce a signed/notarized macOS distributable and test fresh install, update and restore.
2. Build and install Android release on the Android device.
3. Build/deploy Web with the same authentication and synced database.
4. Add automated smoke tests and backup/restore release checks.
5. Only then start Windows/iOS port verification.

---

## 14. Priority matrix

| Priority | Work item | Why it comes first |
|---|---|---|
| P0 | Identify live code, back up, run analyze/tests | Prevent editing the wrong snapshot and uncover current blockers |
| P0 | Verify balance and ledger invariants | Financial correctness is the foundation of every report |
| P0 | Verify database migrations and Trash recovery | Protect existing financial data |
| P1 | Resolve navigation mismatch; finish transaction/calendar/emergency flows | Makes the current local app coherent and usable |
| P1 | Complete investment BUY/SELL and portfolio tests | Prevents cash/asset double counting and quantity errors |
| P1 | Unified quota-aware market refresh | Prevents API exhaustion and stale/misleading quotes |
| P1 | Copper/Scrap source-backed city/category logic | Prevents unsupported local prices |
| P2 | Import/export and encrypted backup | Improves data portability and recovery |
| P2 | Authentication, sync and device management | Required for Mac/Android/Web shared account |
| P2 | Android notification capture | High-value workflow, but must be consent-driven and reliable |
| P3 | Advanced widgets, forecasting and extra tools | Add after core accounting/sync are stable |
| P3 | Windows and iOS | Later platform expansion |

---

## 15. Regression checklist for every meaningful code change

- [ ] Project compiles for the intended target.
- [ ] `flutter analyze` has no new errors.
- [ ] Relevant unit/widget tests pass.
- [ ] No existing account, transaction, budget or investment data is lost.
- [ ] Total Balance remains Cash + Card + UPI only.
- [ ] Transfers do not inflate income/expense or combined balance.
- [ ] Investment BUY/SELL affects the selected cash account correctly and once.
- [ ] Market updates do not alter money-account balances.
- [ ] Emergency remains outside regular budgets and has a reason.
- [ ] Trash restore reverses the deleted state and restores account effects correctly.
- [ ] Notifications and permissions fail gracefully when denied/unavailable.
- [ ] API failure leaves the last good quote visible and clearly marked stale.
- [ ] No unsupported city/material price is displayed.
- [ ] Layout works on macOS desktop and Android mobile widths.
- [ ] Text remains readable in light/dark and custom themes.
- [ ] The user-facing display name remains separate from internal `mymoney` identifiers.

---

## 16. Rules for the next ChatGPT conversation

Paste or attach this handover report at the beginning of the new conversation, then use the following as operating instructions:

> You are continuing development of my existing Flutter project MyMoney / My Money. Treat the attached handover as the project source of truth for requirements and prior decisions. Do not restart the project, redesign the architecture without reason, or ask me to repeat decisions already documented. Keep internal names/package/import/database paths as `mymoney`; use `My Money` only as the display name where supported. Preserve existing data and make a backup/checkpoint before risky edits. Before changing code, identify the actual current file/version and inspect the relevant source. Give complete replacement files or precise patch steps, not vague fragments. Do not ask me to upload the entire project repeatedly; request only the exact current files genuinely needed for the next task. After each meaningful change, provide commands to run `flutter analyze`, relevant tests and the target build, and help diagnose the exact output. Never claim a test/build passed unless its output confirms it. Respect the accounting invariant: Total Balance = Cash + Card + UPI; investments are separate; BUY reduces available money and is classified as investment expense where appropriate; emergency is excluded from normal budgets. Free market data only; no invented quotes or unsupported locations. Continue in small, verifiable steps and keep a concise change log.

### Suggested first message in the new chat

“Continue from the attached MyMoney handover. First help me establish the current source-of-truth state of the Flutter project and identify the latest files/versions. Do not change code yet. Tell me the current implementation status and the safest next step based on the handover and the source files I provide.”

---

## 17. Saved source artifacts worth keeping as reference

These names were found in the Library. File names may have suffixes because multiple revisions were saved; compare their content and timestamp before choosing one.

| Artifact | What it helps verify |
|---|---|
| `main.dart` | Main Flutter app snapshot, theme controller, dashboard and navigation |
| `main_calendar_fixed.dart` | Later main-screen copy with explicit isolation of investment-loading errors and Calendar/transaction improvements |
| `app_database.dart` | SQLite schema version 8, table definitions, indexes and migrations |
| `account_repository.dart` / `account_repository(1).dart` / `(2)` | Account CRUD, soft delete, restore and dependency protection |
| `transaction_repository.dart` | Atomic transaction/account balance operations, filters, soft delete/restore and permanent deletion |
| `transaction_repository_test.dart` | Add/read and soft-delete/restore/permanent-delete tests |
| `app_database_test.dart` | Schema table checks and account insert/read test |
| `widget_test.dart` | Dashboard launch test and SQLite/SharedPreferences test setup |
| `budget_repository(1).dart` / `(2)` | Budget records, spend and analytics query; emergency exclusion |
| `budget_alert_service.dart` | 80%/100% alerts and system notification integration |
| `trash_service(3).dart` / `(4)` / later numbered copies | Retention settings, expiry and cleanup across records |
| `trash_screen.dart` / numbered revisions | Trash user interface and restore/permanent-delete actions |
| `investment_repository(4).dart` / `(10).dart` | BUY/SELL atomicity, quantity validation and holdings ledger |
| `investment_screen.dart` / `investment_screen_updated.dart` | Portfolio UI, asset list, holdings and BUY/SELL entry |
| `investment_price_refresh_manager(1–4).dart` | Auto interval, refresh status, cooldown and safe retry logic |
| `market_price_service(1–4).dart` | OroPocket public Indian metal price integration and validation |
| `investment_market_watch(20261203-081811).dart` and numbered revisions | Indian gold/silver Market Watch UI and refresh controls |
| `investment_historical_price_service*.dart` | Historical prices and stored stock series |
| `investment_price_history_section(20261203-081811).dart` | Historical charts, monthly/daily/weekly movement and histogram analysis |
| `copper_scrap_market_service.dart` | National Recycling page parser, publication date/rate validation and covered localities |
| `copper_scrap_market_section.dart` / `copper_scrap_market_section_fixed.dart` | Copper/Scrap UI, city selection, cache/history, no-quote handling |
| `AndroidManifest.xml` | Android Internet and notifications permissions; current launcher label |
| `flutter_native_integration.env` and `flutter_export_environment.sh` | Saved Mac Flutter path, target and Flutter/Dart build versions |

---

## 18. Open questions to resolve only when relevant

These are not questions that need to block starting work. Resolve them when the relevant phase begins:

1. Which exact Git branch and current local `lib/main.dart` are active after the saved `main_calendar_fixed.dart` copy?
2. Are the existing transfer table and CRUD screens fully implemented in the working tree?
3. Which analysis widgets are already implemented vs still placeholders?
4. What cloud backend/authentication provider (if any) has been selected? None was verified in the saved code.
5. Which provider quotas and terms are currently valid for each market source? The code snapshots are not a live verification of provider availability.
6. Should UPI provider be represented as subaccounts, payment-method metadata, or both? Preserve the requested PhonePe/GPay/FamPay/Others distinction.
7. Which exact five top-level sections should be retained after the existing screens are reviewed?

---

## 19. Final handover summary

MyMoney has a meaningful local-first Flutter/SQLite foundation for finance, budgets, emergency records, investments, Trash, Calendar, themes and initial market-data flows. First audit the live repository and run tests; then verify accounting, consolidate navigation, complete safe market refresh, and deliver backup/import-export, cloud sync, Android notification-assisted capture and Web. Windows/iOS remain later. Begin with a source-of-truth audit—not a rewrite—and preserve the database and accounting invariants.
