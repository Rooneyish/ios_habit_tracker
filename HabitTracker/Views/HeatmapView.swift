import SwiftUI

struct HeatmapView: View {
    @EnvironmentObject private var store: HabitStore
    let habit: Habit
    var compact: Bool = false
    var onCellTapped: ((Date) -> Void)?
    var onCellLongPressed: ((Date) -> Void)?

    private let weekCount = 53
    private let dayCount = 7

    var body: some View {
        let today = Date().startOfDay
        let gridEndWeekStart = store.startOfWeek(containing: today)
        let gridStart = gridEndWeekStart.addingDays(-(weekCount - 1) * dayCount)
        let cellSize: CGFloat = compact ? 8 : 12
        let spacing: CGFloat = compact ? 2 : 3
        let todayWeekIndex = (weekCount - 1)

        ScrollView(.horizontal, showsIndicators: false) {
            ScrollViewReader { proxy in
                HStack(alignment: .top, spacing: spacing) {
                    ForEach(0..<weekCount, id: \.self) { weekIndex in
                        VStack(spacing: spacing) {
                            ForEach(0..<dayCount, id: \.self) { dayIndex in
                                let date = gridStart.addingDays(weekIndex * dayCount + dayIndex)
                                cellView(for: date, size: cellSize)
                            }
                        }
                        .id(weekIndex)
                    }
                }
                .padding(.vertical, compact ? 4 : 8)
                .onAppear {
                    proxy.scrollTo(todayWeekIndex, anchor: .trailing)
                }
            }
        }
    }

    @ViewBuilder
    private func cellView(for date: Date, size: CGFloat) -> some View {
        let today = Date().startOfDay
        let isFuture = date > today
        let completed = store.isCompleted(habitId: habit.id, on: date)
        let hasJournal = store.hasJournal(habitId: habit.id, on: date)
        let accent = Color(hex: habit.colorHex)

        RoundedRectangle(cornerRadius: 2)
            .fill(cellColor(completed: completed, isFuture: isFuture, accent: accent))
            .frame(width: size, height: size)
            .overlay(
                RoundedRectangle(cornerRadius: 2)
                    .strokeBorder(hasJournal ? Color.primary.opacity(0.5) : Color.clear, lineWidth: 1)
            )
            .overlay(
                Group {
                    if hasJournal && !compact {
                        Circle()
                            .fill(Color.primary.opacity(0.6))
                            .frame(width: 3, height: 3)
                    }
                }
            )
            .opacity(isFuture ? 0.25 : 1)
            .onTapGesture {
                guard !isFuture else { return }
                if let onCellTapped {
                    onCellTapped(date)
                } else {
                    store.toggleCompletion(habitId: habit.id, on: date)
                }
            }
            .onLongPressGesture {
                guard !isFuture else { return }
                if let onCellLongPressed {
                    onCellLongPressed(date)
                }
            }
    }

    private func cellColor(completed: Bool, isFuture: Bool, accent: Color) -> Color {
        if isFuture {
            return Color.secondary.opacity(0.12)
        }
        if completed {
            return accent
        }
        return Color.secondary.opacity(0.2)
    }
}
