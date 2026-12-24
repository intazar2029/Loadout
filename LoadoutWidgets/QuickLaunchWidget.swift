import SwiftUI
import WidgetKit

struct QuickLaunchEntry: TimelineEntry {
    let date: Date
}

struct QuickLaunchProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuickLaunchEntry {
        QuickLaunchEntry(date: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (QuickLaunchEntry) -> Void) {
        completion(QuickLaunchEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuickLaunchEntry>) -> Void) {
        let entry = QuickLaunchEntry(date: .now)
        completion(Timeline(entries: [entry], policy: .never))
    }
}

struct QuickLaunchWidget: Widget {
    let kind: String = "QuickLaunchWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuickLaunchProvider()) { entry in
            QuickLaunchWidgetView(entry: entry)
        }
        .configurationDisplayName("Loadout Quick Launch")
        .description("Jump straight into a workout, meal log, or focus timer.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryInline,
            .accessoryCircular
        ])
    }
}

private struct QuickLaunchWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: QuickLaunchEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
                .containerBackground(for: .widget) {
                    LinearGradient(
                        colors: [Color(red: 0.13, green: 0.13, blue: 0.15), Color(red: 0.08, green: 0.08, blue: 0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .widgetURL(DeepLink.startWorkout.url)

        case .systemMedium:
            mediumView
                .containerBackground(for: .widget) {
                    LinearGradient(
                        colors: [Color(red: 0.13, green: 0.13, blue: 0.15), Color(red: 0.08, green: 0.08, blue: 0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .widgetURL(DeepLink.startWorkout.url)

        case .accessoryInline:
            Label("Start Loadout", systemImage: "dumbbell.fill")
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(DeepLink.startWorkout.url)

        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 1) {
                    Image(systemName: "dumbbell.fill")
                        .font(.system(size: 16, weight: .bold))
                    Text("GO")
                        .font(.system(size: 9, weight: .heavy))
                }
            }
            .containerBackground(.fill.tertiary, for: .widget)
            .widgetURL(DeepLink.startWorkout.url)

        @unknown default:
            smallView
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(DeepLink.startWorkout.url)
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "dumbbell.fill")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.orange)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer()

            Text("Loadout")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.65))
            Text("Start\nWorkout")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
                .lineSpacing(1)
        }
        .padding(4)
    }

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Loadout", systemImage: "bolt.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.orange)
                Spacer()
                Text("Quick Launch")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.55))
            }

            HStack(spacing: 10) {
                quickTile(link: .startWorkout, title: "Workout", icon: "dumbbell.fill", color: .orange)
                quickTile(link: .logMeal, title: "Log Meal", icon: "fork.knife", color: .green)
                quickTile(link: .focus, title: "Focus", icon: "timer", color: .indigo)
            }
        }
        .padding(4)
    }

    private func quickTile(link: DeepLink, title: String, icon: String, color: Color) -> some View {
        Link(destination: link.url) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}
