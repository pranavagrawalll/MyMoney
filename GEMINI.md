# MyMoney / My Money — Workspace Rules

Read `docs/HANDOVER.md` first and treat it as the source of truth for requirements, database schema (v8), and roadmap.

## Non-Negotiable Accounting Rules
- **Total Balance = Cash + Card + UPI only.** Investment holdings and market values are strictly separate and never added to Total Balance.
- **Investment BUY:** Reduces available money in the selected account and counts as an investment expense in expense views (do not double-count across ledgers). Never count invested principal as savings.
- **Investment SELL:** Credits sale proceeds to the selected money account and reduces holding quantity (block over-selling).
- **Transfers:** Move money between Cash/Card/UPI without inflating income/expense or changing Total Balance.
- **Emergency Transactions:** Deduct from the selected account, require a non-empty reason, and are strictly excluded from standard budget limits/usage.

## Naming & Architecture
- Keep internal project, package, import, and SQLite database (`mymoney.db`) names as `mymoney`. Use **My Money** only for user-facing display labels.
- Local-first SQLite architecture: repositories own all DB mutations inside atomic SQLite transactions; UI widgets never mutate balances directly.
- Free market APIs/public sources only—no paid APIs, no synthetic/estimated quotes, and no unsupported locations (e.g., do not show Jalgaon or All India for Copper/Scrap unless backed by a verified live source).

## Workflow Discipline
- Never overwrite existing files blindly or rewrite the app from scratch.
- Always run `flutter analyze` and relevant `flutter test` suites after code changes and verify real terminal output.