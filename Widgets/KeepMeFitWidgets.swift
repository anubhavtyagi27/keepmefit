import AppIntents
import SwiftUI
import WidgetKit

@main
struct KeepMeFitWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        ShoppingWidget()
        CookingLiveActivity()
        LogControl()
        CheckInControl()
        ShoppingControl()
    }
}

struct GlanceEntry: TimelineEntry {
    let date: Date
    let glance: Glance

    var today: Int { Glance.dayNumber(date) }

    /// Today's meals still to be eaten or answered, soonest first.
    var waiting: [Glance.Meal] {
        glance.meals(on: today).filter { !$0.isEaten }
    }

    /// The meal to show first: the next one whose time has not passed.
    var next: Glance.Meal? {
        let hour = Calendar.current.component(.hour, from: date)
        return waiting.first { hour < $0.overHour } ?? waiting.last
    }
}

/// One entry for each time of day the answer changes, for today and tomorrow.
struct GlanceProvider: TimelineProvider {
    func placeholder(in context: Context) -> GlanceEntry {
        GlanceEntry(date: .now, glance: Glance())
    }

    func getSnapshot(in context: Context, completion: @escaping (GlanceEntry) -> Void) {
        completion(GlanceEntry(date: .now, glance: Glance.read()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GlanceEntry>) -> Void) {
        let glance = Glance.read()
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: .now)
        let changes = (0...1).flatMap { day in
            [0, 11, 15, 18, 21].compactMap { hour in
                calendar.date(byAdding: .day, value: day, to: start)
                    .flatMap { calendar.date(bySettingHour: hour, minute: 0, second: 0, of: $0) }
            }
        }
        let dates = [.now] + changes.filter { $0 > .now }
        completion(Timeline(entries: dates.map { GlanceEntry(date: $0, glance: glance) }, policy: .atEnd))
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "today", provider: GlanceProvider()) { entry in
            TodayWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Today's meals")
        .description("What to cook next, and a tap to say you ate it.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: GlanceEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text(entry.next.map { "\($0.slot): \($0.title)" } ?? "Nothing planned")
            case .systemMedium:
                VStack(alignment: .leading, spacing: 4) {
                    if entry.waiting.isEmpty {
                        empty
                    } else {
                        ForEach(entry.waiting.prefix(3)) { meal in
                            HStack {
                                label(meal, lines: 1, titleFont: .subheadline.bold())
                                Spacer()
                                Button(intent: AteMealIntent(meal: meal.id)) {
                                    Label("Ate it", systemImage: "checkmark")
                                        .labelStyle(.iconOnly)
                                }
                                .tint(.green)
                                .controlSize(.small)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
            default:
                VStack(alignment: .leading, spacing: 4) {
                    if let meal = entry.next {
                        label(meal)
                        if family == .systemSmall {
                            Spacer(minLength: 0)
                            Button("Ate it", systemImage: "checkmark", intent: AteMealIntent(meal: meal.id))
                                .font(.caption)
                                .tint(.green)
                        }
                    } else {
                        empty
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .widgetURL(URL(string: entry.waiting.isEmpty ? "keepmefit://plan" : "keepmefit://today"))
    }

    private func label(_ meal: Glance.Meal, lines: Int = 2, titleFont: Font = .headline) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(meal.isLeftover ? "\(meal.slot) · leftovers" : meal.slot)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(meal.title)
                .font(titleFont)
                .lineLimit(lines)
                .widgetAccentable()
        }
    }

    private var empty: some View {
        Text(entry.glance.meals(on: entry.today).isEmpty ? "Nothing planned today" : "All done for today")
            .foregroundStyle(.secondary)
    }
}

struct ShoppingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "shopping", provider: GlanceProvider()) { entry in
            VStack(alignment: .leading, spacing: 4) {
                Label("\(entry.glance.toBuy.count) to buy", systemImage: "basket")
                    .font(.headline)
                    .widgetAccentable()
                ForEach(entry.glance.toBuy.prefix(4), id: \.self) { item in
                    Text(item.capitalized)
                        .font(.caption)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(.fill.tertiary, for: .widget)
            .widgetURL(URL(string: "keepmefit://shopping"))
        }
        .configurationDisplayName("Shopping list")
        .description("What the coming week still needs.")
        .supportedFamilies([.systemSmall])
    }
}
