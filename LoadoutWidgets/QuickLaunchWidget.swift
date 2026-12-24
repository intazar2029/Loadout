import SwiftUI
import WidgetKit

private enum WidgetTheme {
    static let crimson = Color(red: 1.0, green: 0.118, blue: 0.235)
    static let pulseRed = Color(red: 1.0, green: 0.275, blue: 0.373)
    static let cyberCyan = Color(red: 0.17, green: 0.90, blue: 1.0)
    static let neonRose = Color(red: 1.0, green: 0.38, blue: 0.50)
    static let void = Color(red: 0.028, green: 0.028, blue: 0.042)
    static let carbon = Color(red: 0.095, green: 0.032, blue: 0.048)
}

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
                        colors: [WidgetTheme.carbon, WidgetTheme.void],
                        startPoint: .topTrailing,
                        endPoint: .bottomLeading
                    )
                }
                .widgetURL(DeepLink.startWorkout.url)

        case .systemMedium:
            mediumView
                .containerBackground(for: .widget) {
                    LinearGradient(
                        colors: [WidgetTheme.carbon, WidgetTheme.void],
                        startPoint: .topTrailing,
                        endPoint: .bottomLeading
                    )
                }
                .widgetURL(DeepLink.startWorkout.url)

        case .accessoryInline:
            Label("LOADOUT", systemImage: "dumbbell.fill")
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
                    .foregroundStyle(WidgetTheme.crimson)
                Spacer()
                Circle()
                    .fill(WidgetTheme.crimson)
                    .frame(width: 7, height: 7)
            }

            Spacer()

            Text("LOADOUT")
                .font(.system(size: 10, weight: .heavy))
                .tracking(1.6)
                .foregroundStyle(WidgetTheme.pulseRed.opacity(0.9))
            Text("START\nWORKOUT")
                .font(.subheadline.weight(.heavy))
                .foregroundStyle(.white)
                .lineSpacing(1)
        }
        .padding(4)
    }

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(WidgetTheme.crimson)
                        .frame(width: 3, height: 12)
                    Text("LOADOUT")
                        .font(.caption.weight(.heavy))
                        .tracking(1.8)
                        .foregroundStyle(WidgetTheme.pulseRed)
                }
                Spacer()
                Text("HUD LAUNCH")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.45))
            }

            HStack(spacing: 10) {
                quickTile(link: .startWorkout, title: "WORKOUT", icon: "dumbbell.fill", color: WidgetTheme.crimson)
                quickTile(link: .logMeal, title: "FUEL", icon: "flame.fill", color: WidgetTheme.neonRose)
                quickTile(link: .focus, title: "FOCUS", icon: "timer", color: WidgetTheme.cyberCyan)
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
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(0.8)
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(color.opacity(0.42), lineWidth: 1)
            )
        }
    }
}
