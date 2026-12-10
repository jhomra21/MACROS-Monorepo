import SwiftUI
import TipKit

/// Free Insights card: streak stats, the five badges and this week's days, with the weekly flex day control.
struct StreakMilestonesCard: View {
    let today: CalendarDay

    @AppStorage(AppStorageKeys.streakFlexDays) private var flexDays = ""
    @AppStorage(AppStorageKeys.equippedRingSkinDays) private var equippedSkinDays = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var dotSize: CGFloat = 26

    private var fittingDotSize: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? min(dotSize, 26) : dotSize
    }

    var body: some View {
        LoggingStreakReader(today: today) { summary, earnedBadges in
            StreakPaletteReader { palette in
                VStack(alignment: .leading, spacing: 14) {
                    header(summary: summary)
                    badgeRow(earned: earnedBadges, summary: summary, palette: palette)
                    weekSection(summary: summary, palette: palette)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .appCardBackground(cornerRadius: 24)
                .accessibilityIdentifier("milestones-card")
            }
        }
    }

    private func header(summary: LoggingStreakSummary) -> some View {
        let best = max(summary.best, summary.current)
        return VStack(alignment: .leading, spacing: 10) {
            Text("Logging streak")
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            let stats = [
                StreakStat(
                    value: summary.current, caption: "Current", inlineCaption: "current",
                    accessibilityLabel: "Current streak, \(Self.days(summary.current))"),
                StreakStat(
                    value: best, caption: "Best", inlineCaption: "best",
                    accessibilityLabel: "Best streak, \(Self.days(best))"),
                StreakStat(
                    value: summary.totalLoggedDays, caption: "Days logged", inlineCaption: "logged",
                    accessibilityLabel: "\(Self.days(summary.totalLoggedDays)) logged")
            ]
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(stats, id: \.caption) { $0.inlineView }
                }
            } else {
                HStack(alignment: .top, spacing: 8) {
                    ForEach(stats, id: \.caption) { $0.columnView }
                }
            }
        }
    }

    private static func days(_ count: Int) -> String {
        "\(count) \(count == 1 ? "day" : "days")"
    }

    private func badgeRow(
        earned: [StreakBadge],
        summary: LoggingStreakSummary,
        palette: MacroRingPalette
    ) -> some View {
        let next = StreakBadge.allCases.first { !earned.contains($0) }
        let remaining = next.map { $0.days - summary.current }
        let nextCaption = remaining.map { $0 == 1 ? "1 to go" : "\($0) to go" } ?? ""
        return HStack(spacing: 0) {
            ForEach(StreakBadge.allCases, id: \.self) { badge in
                let isNextBadge = badge == next
                let daysRemaining = isNextBadge ? badge.days - summary.current : nil
                let accessibilityLabel = daysRemaining.map {
                    "\(badge.title) badge, \($0) \($0 == 1 ? "day" : "days") to go"
                }
                let isEarned = earned.contains(badge)
                let isEquipped = isEarned && equippedSkinDays == badge.days
                VStack(spacing: 2) {
                    medallionControl(
                        StreakMedallionView(
                            badge: badge,
                            palette: palette,
                            isEarned: isEarned,
                            lockedProgress: isNextBadge ? Double(summary.current) / Double(badge.days) : 0,
                            accessibilityLabel: accessibilityLabel
                                ?? (isEquipped ? "\(badge.title), \(badge.days) days, on Today rings" : nil),
                            diameter: 52,
                            animatesSkin: true
                        )
                        .dynamicTypeSize(...DynamicTypeSize.accessibility2),
                        badge: badge, isEarned: isEarned, isEquipped: isEquipped
                    )
                    Text(isEquipped ? "On Today" : nextCaption)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .opacity(isNextBadge || isEquipped ? 1 : 0)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    /// An earned medallion is a menu that puts its ring skin on the Today rings; a locked one stays a plain image.
    @ViewBuilder
    private func medallionControl(
        _ medallion: some View, badge: StreakBadge, isEarned: Bool, isEquipped: Bool
    ) -> some View {
        if isEarned {
            Menu {
                if isEquipped {
                    Button("Use default rings", systemImage: "checkmark") { equippedSkinDays = 0 }
                } else {
                    Button("Use on Today rings") { equippedSkinDays = badge.days }
                }
            } label: {
                medallion
            }
            .buttonStyle(.plain)
        } else {
            medallion
        }
    }

    private func weekSection(summary: LoggingStreakSummary, palette: MacroRingPalette) -> some View {
        let week = summary.currentWeek
        let marks = FlexDayMarks.days(from: flexDays, calendar: today.resolvedCalendar)
        let markedDay = week.first { marks.contains($0.day) }?.day

        return VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text("This week").font(.subheadline.weight(.semibold))
                    Spacer()
                    flexMenu(week: week.map(\.day), markedDay: markedDay)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("This week").font(.subheadline.weight(.semibold))
                    flexMenu(week: week.map(\.day), markedDay: markedDay)
                }
            }
            HStack(spacing: 0) {
                ForEach(week, id: \.day) { entry in
                    dayDot(entry, palette: palette)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func dayDot(_ entry: LoggingStreakSummary.Day, palette: MacroRingPalette) -> some View {
        VStack(spacing: 6) {
            dot(for: entry.state, palette: palette)
                .frame(width: fittingDotSize, height: fittingDotSize)
            Text(entry.day.weekdayNarrowTitle)
                .font(.caption2)
                .foregroundStyle(entry.day == today ? .primary : .secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(entry.day.weekdayAccessibilityTitle)
        .accessibilityValue(entry.state.accessibilityText)
    }

    @ViewBuilder
    private func dot(for state: LoggingStreakSummary.DayState, palette: MacroRingPalette) -> some View {
        switch state {
        case .logged:
            Circle().fill(palette.protein)
                .overlay {
                    Image(systemName: "checkmark")
                        .font(.system(size: fittingDotSize * 0.42, weight: .bold))
                        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                        .foregroundStyle(.white)
                }
        case .flex:
            ZStack {
                Circle().stroke(palette.carbs, lineWidth: 2)
                Image(systemName: "leaf.fill")
                    .font(.system(size: fittingDotSize * 0.45))
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .foregroundStyle(palette.carbs)
            }
        case .missed:
            Circle().stroke(.tertiary, lineWidth: 1.5)
        case .future:
            Circle().fill(Color.secondary.opacity(0.14))
        }
    }

    private func flexMenu(week: [CalendarDay], markedDay: CalendarDay?) -> some View {
        Menu {
            ForEach(week.filter { $0 >= today }, id: \.self) { day in
                Button {
                    flexDays = FlexDayMarks.setting(day, inWeek: week, stored: flexDays)
                    FlexDayTip().invalidate(reason: .actionPerformed)
                } label: {
                    if day == markedDay {
                        Label(day.weekdayName, systemImage: "checkmark")
                    } else {
                        Text(day.weekdayName)
                    }
                }
            }
            if markedDay != nil {
                Divider()
                Button("Remove flex day", role: .destructive) {
                    flexDays = FlexDayMarks.setting(nil, inWeek: week, stored: flexDays)
                }
            }
        } label: {
            Label(markedDay.map { "Flex day: \($0.weekdayName)" } ?? "Plan a flex day", systemImage: "leaf")
                .font(.subheadline)
        }
        .buttonStyle(.glass)
        .controlSize(.small)
        .popoverTip(FlexDayTip())
        .accessibilityIdentifier("flex-day-menu")
        .accessibilityHint("Choose a day this week that will not break your streak")
    }
}

private struct StreakStat {
    let value: Int
    let caption: String
    let inlineCaption: String
    let accessibilityLabel: String

    var columnView: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(value)")
                .font(.title3.bold().monospacedDigit())
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    var inlineView: some View {
        (Text("\(value)").font(.title3.bold().monospacedDigit())
            + Text(" \(value == 1 ? "day" : "days") \(inlineCaption)").foregroundStyle(.secondary))
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
    }
}

/// One-time hint for the flex day menu. It ends when dismissed or once a flex day is chosen.
private struct FlexDayTip: Tip {
    var title: Text { Text("Flex day") }
    var message: Text? { Text("One day a week can be skipped without breaking your streak.") }
}

private extension LoggingStreakSummary.DayState {
    var accessibilityText: String {
        switch self {
        case .logged: "Logged"
        case .flex: "Flex day"
        case .missed: "Not logged"
        case .future: "Not yet"
        }
    }
}

extension CalendarDay {
    var weekdayName: String {
        let style = Date.FormatStyle(
            date: .omitted, time: .omitted, locale: .current, calendar: resolvedCalendar, timeZone: timeZone
        ).weekday(.wide)
        return isToday ? "Today" : startDate.formatted(style)
    }
}
