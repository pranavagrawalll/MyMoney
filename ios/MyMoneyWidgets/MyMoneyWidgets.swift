import SwiftUI
import WidgetKit
#if canImport(AppIntents)
import AppIntents
#endif

// MARK: - Shared Configuration

private enum MyMoneyWidgetConfig {
    /// Update this App Group ID if you change your Apple Developer Team / Bundle ID.
    static let appGroupId = "group.com.mymoney.widgets"
    static let snapshotKey = "mymoney_widget_snapshot"
    static let customizationKey = "mymoney_widget_customization"

    static let emerald = Color(red: 6 / 255, green: 70 / 255, blue: 53 / 255)
    static let emeraldAccent = Color(red: 32 / 255, green: 164 / 255, blue: 119 / 255)
    static let surface = Color(red: 250 / 255, green: 248 / 255, blue: 244 / 255)
    static let danger = Color(red: 185 / 255, green: 28 / 255, blue: 28 / 255)
    static let muted = Color(red: 89 / 255, green: 101 / 255, blue: 121 / 255)
}

// MARK: - Customization Model

struct MyMoneyWidgetCustomization: Codable {
    var themeId: String = "emerald"
    var backgroundStyle: String = "theme"
    var visualPresetId: String = "emerald_aurora"
    var showMonthlySummary: Bool = true
    var showQuickActions: Bool = true
    var hideBalance: Bool = false

    static let `default` = MyMoneyWidgetCustomization()

    static func load() -> MyMoneyWidgetCustomization {
        guard let defaults = UserDefaults(suiteName: MyMoneyWidgetConfig.appGroupId),
              let raw = defaults.string(forKey: MyMoneyWidgetConfig.customizationKey),
              let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(MyMoneyWidgetCustomization.self, from: data) else {
            return .default
        }
        return decoded
    }

    func save() {
        guard let defaults = UserDefaults(suiteName: MyMoneyWidgetConfig.appGroupId),
              let data = try? JSONEncoder().encode(self),
              let raw = String(data: data, encoding: .utf8) else {
            return
        }
        defaults.set(raw, forKey: MyMoneyWidgetConfig.customizationKey)
    }

    var isLight: Bool {
        backgroundStyle == "theme" && themeId == "minimal_white"
    }

    var backgroundColor: Color {
        switch themeId {
        case "midnight": return Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)
        case "minimal_white": return Color(red: 248 / 255, green: 250 / 255, blue: 252 / 255)
        case "amber": return Color(red: 146 / 255, green: 64 / 255, blue: 14 / 255)
        case "ocean": return Color(red: 12 / 255, green: 74 / 255, blue: 110 / 255)
        default: return MyMoneyWidgetConfig.emerald
        }
    }

    var gradientColors: [Color] {
        switch visualPresetId {
        case "sunset_mesh":
            return [Color(red: 124/255, green: 45/255, blue: 18/255), Color(red: 245/255, green: 158/255, blue: 11/255)]
        case "minimal_grid":
            return [Color(red: 30/255, green: 41/255, blue: 59/255), Color(red: 71/255, green: 85/255, blue: 105/255)]
        case "night_horizon":
            return [Color(red: 15/255, green: 23/255, blue: 42/255), MyMoneyWidgetConfig.emerald]
        default:
            return [MyMoneyWidgetConfig.emerald, Color(red: 21/255, green: 155/255, blue: 112/255)]
        }
    }
}

#if canImport(AppIntents)
@available(iOS 17.0, macOS 14.0, *)
struct ToggleWidgetBalanceVisibilityIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Balance Visibility"
    static var description = IntentDescription("Hide or show your Total Balance directly in the widget without opening MyMoney.")

    func perform() async throws -> some IntentResult {
        var config = MyMoneyWidgetCustomization.load()
        config.hideBalance.toggle()
        config.save()
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

@available(iOS 17.0, macOS 14.0, *)
struct RefreshWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "Refresh MyMoney Widget"
    static var description = IntentDescription("Reload the latest synced balance in the widget.")

    func perform() async throws -> some IntentResult {
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// Instant 1-tap WidgetKit Quick-Log intent (iOS 17+ / macOS 14+).
/// Queues a preset expense directly into the shared App Group container
/// WITHOUT opening the app or redirecting to Login.
/// Note: Apple WidgetKit does not allow arbitrary keyboard text-input popups
/// outside the host app process, so custom amounts deep-link into MyMoney's
/// frictionless Quick-Log popup (bypassing Login via cached session/offline queue).
@available(iOS 17.0, macOS 14.0, *)
struct QuickLogPresetExpenseIntent: AppIntent {
    static var title: LocalizedStringResource = "Quick Log Expense"
    static var description = IntentDescription("Log a preset expense instantly to MyMoney without opening the app.")

    @Parameter(title: "Amount")
    var amount: Double

    @Parameter(title: "Method")
    var method: String

    init() {
        self.amount = 10.0
        self.method = "UPI"
    }

    init(amount: Double, method: String = "UPI") {
        self.amount = amount
        self.method = method
    }

    func perform() async throws -> some IntentResult {
        guard let defaults = UserDefaults(suiteName: MyMoneyWidgetConfig.appGroupId) else {
            return .result()
        }
        let queueKey = "mymoney_widget_quick_log_queue"
        var list: [[String: Any]] = []
        if let raw = defaults.string(forKey: queueKey),
           let data = raw.data(using: .utf8),
           let decoded = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            list = decoded
        }
        let formatter = ISO8601DateFormatter()
        let entry: [String: Any] = [
            "id": "wql_ios_\(Int(Date().timeIntervalSince1970 * 1000))",
            "amount": amount,
            "isIncome": false,
            "method": method,
            "category": "General",
            "title": "Quick Expense",
            "createdAt": formatter.string(from: Date())
        ]
        list.append(entry)
        if let encoded = try? JSONSerialization.data(withJSONObject: list),
           let jsonString = String(data: encoded, encoding: .utf8) {
            defaults.set(jsonString, forKey: queueKey)
        }

        // Update cached snapshot balance immediately for instant feedback
        if let snapRaw = defaults.string(forKey: MyMoneyWidgetConfig.snapshotKey),
           let snapData = snapRaw.data(using: .utf8),
           var snap = try? JSONSerialization.jsonObject(with: snapData) as? [String: Any] {
            let total = (snap["totalBalance"] as? Double) ?? 0.0
            let monthlyExp = (snap["monthlyExpense"] as? Double) ?? 0.0
            let net = (snap["netSavings"] as? Double) ?? 0.0
            snap["totalBalance"] = total - amount
            snap["monthlyExpense"] = monthlyExp + amount
            snap["netSavings"] = net - amount
            if let outData = try? JSONSerialization.data(withJSONObject: snap),
               let outStr = String(data: outData, encoding: .utf8) {
                defaults.set(outStr, forKey: MyMoneyWidgetConfig.snapshotKey)
            }
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
#endif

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
        totalBalance: 0.0,
        monthlyIncome: 0.0,
        monthlyExpense: 0.0,
        netSavings: 0.0,
        dailyExpenses7d: [],
        marketRates: [],
        recentTransactions: [],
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
        let style = MyMoneyWidgetCustomization.load()
        let fg = style.isLight ? MyMoneyWidgetConfig.emerald : Color.white
        let fgMuted = style.isLight ? MyMoneyWidgetConfig.muted : Color.white.opacity(0.75)
        let pillBg = style.isLight ? MyMoneyWidgetConfig.emerald.opacity(0.1) : Color.white.opacity(0.18)

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                EmeraldMBrandMark()
                Text("Total Balance")
                    .font(.caption.weight(.bold))
                    .foregroundColor(fgMuted)
                Spacer()
                #if canImport(AppIntents)
                if #available(iOS 17.0, macOS 14.0, *) {
                    Button(intent: ToggleWidgetBalanceVisibilityIntent()) {
                        Image(systemName: style.hideBalance ? "eye.fill" : "eye.slash.fill")
                            .font(.caption2)
                            .foregroundColor(fgMuted)
                    }
                    .buttonStyle(.plain)
                }
                #endif
            }

            Text(
                style.hideBalance
                    ? "••••••"
                    : formatMoney(entry.snapshot.totalBalance, symbol: entry.snapshot.currencySymbol, decimals: true)
            )
                .font(family == .systemSmall ? .title3.weight(.heavy) : .title2.weight(.heavy))
                .foregroundColor(fg)
                .minimumScaleFactor(0.65)
                .lineLimit(1)

            Text("Cash + Card + UPI")
                .font(.system(size: 10))
                .foregroundColor(fgMuted)

            Spacer(minLength: 2)

            if style.showQuickActions {
                HStack(spacing: 6) {
                    Link(destination: URL(string: "mymoney://add?type=expense")!) {
                        Text(family == .systemSmall ? "- Exp" : "+ Expense")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(fg)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(pillBg)
                            .cornerRadius(8)
                    }
                    Link(destination: URL(string: "mymoney://add?type=income")!) {
                        Text(family == .systemSmall ? "+ Inc" : "+ Income")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(fg)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(pillBg)
                            .cornerRadius(8)
                    }
                    if family != .systemSmall {
                        #if canImport(AppIntents)
                        if #available(iOS 17.0, macOS 14.0, *) {
                            Button(intent: QuickLogPresetExpenseIntent(amount: 10, method: "UPI")) {
                                Text("-₹10")
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(fg)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(pillBg)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                        #endif
                        Link(destination: URL(string: "mymoney://calculator")!) {
                            Text("Calc")
                                .font(.caption2.weight(.bold))
                                .foregroundColor(fg)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(pillBg)
                                .cornerRadius(8)
                        }
                    }
                }
            }
        }
        .padding(12)
        .modifier(DynamicWidgetBackground(style: style))
    }
}

private struct DynamicWidgetBackground: ViewModifier {
    let style: MyMoneyWidgetCustomization

    func body(content: Content) -> some View {
        if style.backgroundStyle == "visual" {
            let gradient = LinearGradient(
                colors: style.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            if #available(iOS 17.0, macOS 14.0, *) {
                content.containerBackground(gradient, for: .widget)
            } else {
                content.background(gradient)
            }
        } else {
            content.myMoneyWidgetBackground(style.backgroundColor)
        }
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
