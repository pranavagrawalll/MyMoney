import SwiftUI
import WidgetKit

// MARK: - Shared Configuration

private enum MyMoneyWidgetConfig {
    /// Update this App Group ID if you change your Apple Developer Team / Bundle ID.
    static let appGroupId = "group.com.mymoney.widgets"
    static let snapshotKey = "mymoney_widget_snapshot"

    static let emerald = Color(red: 6 / 255, green: 70 / 255, blue: 53 / 255)
    static let emeraldAccent = Color(red: 32 / 255, green: 164 / 255, blue: 119 / 255)
    static let surface = Color(red: 250 / 255, green: 248 / 255, blue: 244 / 255)
    static let danger = Color(red: 185 / 255, green: 28 / 255, blue: 28 / 255)
    static let muted = Color(red: 89 / 255, green: 101 / 255, blue: 121 / 255)
}

// MARK: - Snapshot Models

struct MyMoneyDailyExpense: Decodable, Identifiable {
    var id: String { dateIso + dayLabel }
    let dayLabel: String
    let amount: Double
    let dateIso: String
}

struct MyMoneyMarketRate: Decodable, Identifiable {
    var id: String { symbol }
    let symbol: String
    let label: String
    let price: Double
    let changePercent: Double?
    let currency: String
    let unit: String
}

struct MyMoneyTxItem: Decodable, Identifiable {
    let id: String
    let title: String
    let category: String
    let amount: Double
    let isIncome: Bool
    let isTransfer: Bool
    let dateIso: String
}

struct MyMoneyWidgetSnapshot: Decodable {
    let totalBalance: Double
    let monthlyIncome: Double
    let monthlyExpense: Double
    let netSavings: Double
    let dailyExpenses7d: [MyMoneyDailyExpense]
    let marketRates: [MyMoneyMarketRate]
    let recentTransactions: [MyMoneyTxItem]
    let currencySymbol: String
    let updatedAt: String

    static let placeholder = MyMoneyWidgetSnapshot(
        totalBalance: 48250.0,
        monthlyIncome: 75000.0,
        monthlyExpense: 26750.0,
        netSavings: 48250.0,
        dailyExpenses7d: [
            .init(dayLabel: "Mon", amount: 1200, dateIso: "1"),
            .init(dayLabel: "Tue", amount: 850, dateIso: "2"),
            .init(dayLabel: "Wed", amount: 2400, dateIso: "3"),
            .init(dayLabel: "Thu", amount: 600, dateIso: "4"),
            .init(dayLabel: "Fri", amount: 1900, dateIso: "5"),
            .init(dayLabel: "Sat", amount: 3100, dateIso: "6"),
            .init(dayLabel: "Sun", amount: 950, dateIso: "7"),
        ],
        marketRates: [],
        recentTransactions: [
            .init(id: "p1", title: "Groceries", category: "Food", amount: 840, isIncome: false, isTransfer: false, dateIso: "1"),
            .init(id: "p2", title: "Salary", category: "Income", amount: 75000, isIncome: true, isTransfer: false, dateIso: "2"),
        ],
        currencySymbol: "₹",
        updatedAt: ""
    )
}

// MARK: - Timeline Provider

struct MyMoneyEntry: TimelineEntry {
    let date: Date
    let snapshot: MyMoneyWidgetSnapshot
}

struct MyMoneyTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> MyMoneyEntry {
        MyMoneyEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (MyMoneyEntry) -> Void) {
        let snapshot = loadSnapshot() ?? .placeholder
        completion(MyMoneyEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MyMoneyEntry>) -> Void) {
        let snapshot = loadSnapshot() ?? .placeholder
        let entry = MyMoneyEntry(date: Date(), snapshot: snapshot)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadSnapshot() -> MyMoneyWidgetSnapshot? {
        guard let defaults = UserDefaults(suiteName: MyMoneyWidgetConfig.appGroupId),
              let raw = defaults.string(forKey: MyMoneyWidgetConfig.snapshotKey),
              let data = raw.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(MyMoneyWidgetSnapshot.self, from: data)
    }
}

// MARK: - Helpers

private func formatMoney(_ value: Double, symbol: String = "₹", decimals: Bool = false) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.minimumFractionDigits = decimals ? 2 : 0
    formatter.maximumFractionDigits = decimals ? 2 : 0
    let absStr = formatter.string(from: NSNumber(value: abs(value))) ?? "\(abs(value))"
    return value < 0 ? "-\(symbol)\(absStr)" : "\(symbol)\(absStr)"
}

private struct EmeraldMBrandMark: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white.opacity(0.18))
                .frame(width: 22, height: 22)
            Text("M")
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
    }
}

private extension View {
    @ViewBuilder
    func myMoneyWidgetBackground(_ color: Color) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            containerBackground(color, for: .widget)
        } else {
            background(color)
        }
    }
}

// MARK: - 1. Quick-Add & Balance Widget

struct QuickBalanceWidgetView: View {
    let entry: MyMoneyEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                EmeraldMBrandMark()
                Text("Total Balance")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white.opacity(0.85))
                Spacer()
            }

            Text(formatMoney(entry.snapshot.totalBalance, symbol: entry.snapshot.currencySymbol, decimals: true))
                .font(family == .systemSmall ? .title3.weight(.heavy) : .title2.weight(.heavy))
                .foregroundColor(.white)
                .minimumScaleFactor(0.65)
                .lineLimit(1)

            Text("Cash + Card + UPI")
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.68))

            Spacer(minLength: 2)

            HStack(spacing: 6) {
                Link(destination: URL(string: "mymoney://add?type=expense")!) {
                    Text(family == .systemSmall ? "- Exp" : "+ Expense")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.18))
                        .cornerRadius(8)
                }
                Link(destination: URL(string: "mymoney://add?type=income")!) {
                    Text(family == .systemSmall ? "+ Inc" : "+ Income")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.18))
                        .cornerRadius(8)
                }
                if family != .systemSmall {
                    Link(destination: URL(string: "mymoney://calculator")!) {
                        Text("Calc")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.18))
                            .cornerRadius(8)
                    }
                }
            }
        }
        .padding(12)
        .myMoneyWidgetBackground(MyMoneyWidgetConfig.emerald)
    }
}

struct MyMoneyQuickBalanceWidget: Widget {
    let kind: String = "MyMoneyQuickBalanceWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MyMoneyTimelineProvider()) { entry in
            QuickBalanceWidgetView(entry: entry)
        }
        .configurationDisplayName("MyMoney Balance")
        .description("Total balance with quick + Expense, + Income, and Calculator shortcuts.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 2. Monthly Summary & 7-Day Mini Graph Widget

struct MonthlySummaryWidgetView: View {
    let entry: MyMoneyEntry

    var body: some View {
        let maxExpense = max(entry.snapshot.dailyExpenses7d.map(\.amount).max() ?? 1, 1)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Monthly Summary")
                    .font(.caption.weight(.heavy))
                    .foregroundColor(MyMoneyWidgetConfig.emerald)
                Spacer()
                Text("7D Trend")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(MyMoneyWidgetConfig.emeraldAccent)
            }

            HStack {
                summaryCol("Income", formatMoney(entry.snapshot.monthlyIncome, symbol: entry.snapshot.currencySymbol), MyMoneyWidgetConfig.emerald)
                Spacer()
                summaryCol("Expense", formatMoney(entry.snapshot.monthlyExpense, symbol: entry.snapshot.currencySymbol), MyMoneyWidgetConfig.danger)
                Spacer()
                summaryCol("Savings", formatMoney(entry.snapshot.netSavings, symbol: entry.snapshot.currencySymbol), MyMoneyWidgetConfig.emerald)
            }

            Spacer(minLength: 4)

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(entry.snapshot.dailyExpenses7d) { point in
                    let ratio = max(0.12, point.amount / maxExpense)
                    VStack(spacing: 3) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(MyMoneyWidgetConfig.emerald.opacity(0.12))
                                .frame(height: 46)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(MyMoneyWidgetConfig.emerald)
                                .frame(height: 46 * ratio)
                        }
                        Text(String(point.dayLabel.prefix(2)))
                            .font(.system(size: 9))
                            .foregroundColor(MyMoneyWidgetConfig.muted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(12)
        .widgetURL(URL(string: "mymoney://analytics"))
        .myMoneyWidgetBackground(MyMoneyWidgetConfig.surface)
    }

    private func summaryCol(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(size: 10))
                .foregroundColor(MyMoneyWidgetConfig.muted)
            Text(value)
                .font(.caption.weight(.bold))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }
}

struct MyMoneyMonthlySummaryWidget: Widget {
    let kind: String = "MyMoneyMonthlySummaryWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MyMoneyTimelineProvider()) { entry in
            MonthlySummaryWidgetView(entry: entry)
        }
        .configurationDisplayName("Monthly Summary")
        .description("Income, Expense, Savings, and a 7-day spending bar chart.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

// MARK: - 3. Live Market Rates Widget

struct MarketRatesWidgetView: View {
    let entry: MyMoneyEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Live Market Rates")
                    .font(.caption.weight(.heavy))
                    .foregroundColor(MyMoneyWidgetConfig.emerald)
                Spacer()
                Text("Cached")
                    .font(.system(size: 10))
                    .foregroundColor(MyMoneyWidgetConfig.muted)
            }

            if entry.snapshot.marketRates.isEmpty {
                Spacer()
                Text("Open Live Markets in MyMoney to cache latest rates.")
                    .font(.caption)
                    .foregroundColor(MyMoneyWidgetConfig.muted)
                Spacer()
            } else {
                ForEach(entry.snapshot.marketRates.prefix(4)) { rate in
                    HStack {
                        Text(rate.label)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.primary)
                        Spacer()
                        Text(formatMoney(rate.price, symbol: "₹", decimals: true) + (rate.unit.isEmpty ? "" : "/\(rate.unit)"))
                            .font(.caption.weight(.bold))
                            .foregroundColor(MyMoneyWidgetConfig.emerald)
                        if let delta = rate.changePercent {
                            Text(String(format: "%+.2f%%", delta))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(delta >= 0 ? MyMoneyWidgetConfig.emeraldAccent : MyMoneyWidgetConfig.danger)
                        }
                    }
                }
            }
        }
        .padding(12)
        .widgetURL(URL(string: "mymoney://markets"))
        .myMoneyWidgetBackground(MyMoneyWidgetConfig.surface)
    }
}

struct MyMoneyMarketRatesWidget: Widget {
    let kind: String = "MyMoneyMarketRatesWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MyMoneyTimelineProvider()) { entry in
            MarketRatesWidgetView(entry: entry)
        }
        .configurationDisplayName("Live Market Rates")
        .description("Watchlist rates updated from cached MyMoney market data.")
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - 4. Recent Transactions Widget

struct RecentTransactionsWidgetView: View {
    let entry: MyMoneyEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Recent Transactions")
                    .font(.caption.weight(.heavy))
                    .foregroundColor(MyMoneyWidgetConfig.emerald)
                Spacer()
                Link(destination: URL(string: "mymoney://add?type=expense")!) {
                    Text("+")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                        .frame(width: 24, height: 24)
                        .background(MyMoneyWidgetConfig.emerald)
                        .cornerRadius(7)
                }
            }

            if entry.snapshot.recentTransactions.isEmpty {
                Spacer()
                Text("No recent transactions yet.")
                    .font(.caption)
                    .foregroundColor(MyMoneyWidgetConfig.muted)
                Spacer()
            } else {
                ForEach(entry.snapshot.recentTransactions.prefix(4)) { tx in
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(tx.title)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                            Text(tx.category)
                                .font(.system(size: 10))
                                .foregroundColor(MyMoneyWidgetConfig.muted)
                        }
                        Spacer()
                        let sign = tx.isTransfer ? "" : (tx.isIncome ? "+" : "-")
                        Text("\(sign)\(formatMoney(tx.amount, symbol: entry.snapshot.currencySymbol))")
                            .font(.caption.weight(.bold))
                            .foregroundColor(tx.isTransfer ? .secondary : (tx.isIncome ? MyMoneyWidgetConfig.emerald : MyMoneyWidgetConfig.danger))
                    }
                    Divider()
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .widgetURL(URL(string: "mymoney://analytics"))
        .myMoneyWidgetBackground(MyMoneyWidgetConfig.surface)
    }
}

struct MyMoneyRecentTransactionsWidget: Widget {
    let kind: String = "MyMoneyRecentTransactionsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MyMoneyTimelineProvider()) { entry in
            RecentTransactionsWidgetView(entry: entry)
        }
        .configurationDisplayName("Recent Transactions")
        .description("Shows your latest 4 transactions with a quick + button.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

// MARK: - Bundle

@main
struct MyMoneyWidgetsBundle: WidgetBundle {
    var body: some Widget {
        MyMoneyQuickBalanceWidget()
        MyMoneyMonthlySummaryWidget()
        MyMoneyMarketRatesWidget()
        MyMoneyRecentTransactionsWidget()
    }
}
