#!/usr/bin/env python3
"""
Desktop preview of the iOS habit tracker.

Mimics Shared/Models + HabitStore.swift and HeatmapView grid layout.
Loads habits.json, shows a clickable 53x7 heatmap, prints streaks to the terminal.
"""

from __future__ import annotations

import json
import os
import sys
import uuid
from dataclasses import dataclass, field
from datetime import date, datetime, timedelta
from typing import Any

import tkinter as tk
from tkinter import font as tkfont

DATA_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "habits.json")
WEEK_COUNT = 53
DAY_COUNT = 7
WEEK_STARTS_ON_SUNDAY = True
SWIFT_REFERENCE = datetime(2001, 1, 1)
DEFAULT_COLOR = "#33C758"

# --- Date helpers (Date+Day.swift) ---


def start_of_day(value: date | datetime) -> date:
    if isinstance(value, datetime):
        return value.date()
    return value


def days_between(start: date, end: date) -> int:
    return (start_of_day(end) - start_of_day(start)).days


def weekday_index(day: date, week_starts_on_sunday: bool) -> int:
    # Swift Calendar.weekday: Sunday=1 .. Saturday=7
    swift_weekday = (day.isoweekday() % 7) + 1
    if week_starts_on_sunday:
        return swift_weekday - 1
    return (swift_weekday + 5) % 7


def start_of_week(day: date, week_starts_on_sunday: bool = WEEK_STARTS_ON_SUNDAY) -> date:
    return day - timedelta(days=weekday_index(day, week_starts_on_sunday))


def parse_date(value: Any) -> date:
    """Accept YYYY-MM-DD, ISO-8601 strings, or Swift JSONEncoder timestamps."""
    if isinstance(value, (int, float)):
        return (SWIFT_REFERENCE + timedelta(seconds=value)).date()
    if isinstance(value, str):
        if len(value) == 10 and value[4] == "-":
            return date.fromisoformat(value)
        normalized = value.replace("Z", "+00:00")
        return datetime.fromisoformat(normalized).date()
    raise ValueError(f"Unsupported date value: {value!r}")


def format_date(day: date) -> str:
    return day.isoformat()


def hex_to_rgb(hex_color: str) -> tuple[int, int, int]:
    cleaned = hex_color.lstrip("#")
    if len(cleaned) != 6:
        return (51, 199, 88)
    return tuple(int(cleaned[i : i + 2], 16) for i in (0, 2, 4))  # type: ignore[misc]


def blend(hex_color: str, toward_white: float) -> str:
    r, g, b = hex_to_rgb(hex_color)
    mix = lambda c: int(c + (255 - c) * toward_white)
    return f"#{mix(r):02x}{mix(g):02x}{mix(b):02x}"


# --- Models (Shared/Models) ---


@dataclass
class Habit:
    id: str
    name: str
    color_hex: str = DEFAULT_COLOR
    reminder_hour: int | None = None
    reminder_minute: int | None = None
    created_at: date = field(default_factory=date.today)

    @classmethod
    def from_json(cls, raw: dict[str, Any]) -> Habit:
        return cls(
            id=str(raw["id"]),
            name=raw["name"],
            color_hex=raw.get("colorHex") or raw.get("color") or DEFAULT_COLOR,
            reminder_hour=raw.get("reminderHour"),
            reminder_minute=raw.get("reminderMinute"),
            created_at=parse_date(raw.get("createdAt", date.today().isoformat())),
        )

    def to_json(self) -> dict[str, Any]:
        return {
            "id": self.id,
            "name": self.name,
            "colorHex": self.color_hex,
            "reminderHour": self.reminder_hour,
            "reminderMinute": self.reminder_minute,
            "createdAt": format_date(self.created_at),
        }


@dataclass
class HabitCompletion:
    habit_id: str
    date: date

    @classmethod
    def from_json(cls, raw: dict[str, Any]) -> HabitCompletion:
        return cls(habit_id=str(raw["habitId"]), date=parse_date(raw["date"]))

    def to_json(self) -> dict[str, Any]:
        return {"habitId": self.habit_id, "date": format_date(self.date)}


@dataclass
class JournalEntry:
    id: str
    habit_id: str
    date: date
    note: str

    @classmethod
    def from_json(cls, raw: dict[str, Any]) -> JournalEntry:
        return cls(
            id=str(raw.get("id", uuid.uuid4())),
            habit_id=str(raw["habitId"]),
            date=parse_date(raw["date"]),
            note=raw["note"],
        )

    def to_json(self) -> dict[str, Any]:
        return {
            "id": self.id,
            "habitId": self.habit_id,
            "date": format_date(self.date),
            "note": self.note,
        }


@dataclass
class HabitData:
    habits: list[Habit] = field(default_factory=list)
    completions: list[HabitCompletion] = field(default_factory=list)
    journal_entries: list[JournalEntry] = field(default_factory=list)

    @classmethod
    def from_json(cls, raw: dict[str, Any]) -> HabitData:
        return cls(
            habits=[Habit.from_json(h) for h in raw.get("habits", [])],
            completions=[HabitCompletion.from_json(c) for c in raw.get("completions", [])],
            journal_entries=[JournalEntry.from_json(j) for j in raw.get("journalEntries", [])],
        )

    def to_json(self) -> dict[str, Any]:
        return {
            "habits": [h.to_json() for h in self.habits],
            "completions": [c.to_json() for c in self.completions],
            "journalEntries": [j.to_json() for j in self.journal_entries],
        }


# --- HabitStore.swift logic ---


class HabitStore:
    def __init__(self, path: str = DATA_FILE) -> None:
        self.path = path
        self.data = HabitData()
        self.week_starts_on_sunday = WEEK_STARTS_ON_SUNDAY
        self.load()

    def load(self) -> None:
        if not os.path.exists(self.path):
            self.data = self._default_data()
            self.save()
            return
        try:
            with open(self.path, encoding="utf-8") as handle:
                self.data = HabitData.from_json(json.load(handle))
        except (OSError, json.JSONDecodeError, ValueError, KeyError):
            self.data = HabitData()

    def save(self) -> None:
        payload = json.dumps(self.data.to_json(), indent=2)
        tmp_path = f"{self.path}.tmp"
        with open(tmp_path, "w", encoding="utf-8") as handle:
            handle.write(payload)
        os.replace(tmp_path, self.path)

    def _default_data(self) -> HabitData:
        habit_id = str(uuid.uuid4())
        today = date.today()
        habit = Habit(id=habit_id, name="Deep Work Blocks", color_hex=DEFAULT_COLOR)
        completions = [
            HabitCompletion(habit_id=habit_id, date=today - timedelta(days=offset))
            for offset in range(1, 5)
        ]
        return HabitData(habits=[habit], completions=completions)

    def is_completed(self, habit_id: str, day: date) -> bool:
        target = start_of_day(day)
        return any(c.habit_id == habit_id and c.date == target for c in self.data.completions)

    def toggle_completion(self, habit_id: str, day: date) -> None:
        target = start_of_day(day)
        today = date.today()
        for index, completion in enumerate(self.data.completions):
            if completion.habit_id == habit_id and completion.date == target:
                del self.data.completions[index]
                self.save()
                return
        if target > today:
            return
        self.data.completions.append(HabitCompletion(habit_id=habit_id, date=target))
        self.save()

    def completion_dates(self, habit_id: str) -> list[date]:
        return sorted({c.date for c in self.data.completions if c.habit_id == habit_id})

    def current_streak(self, habit_id: str) -> int:
        return self._streak_ending_at(habit_id, date.today())

    def longest_streak(self, habit_id: str) -> int:
        dates = self.completion_dates(habit_id)
        if not dates:
            return 0
        longest = 1
        current = 1
        for index in range(1, len(dates)):
            gap = days_between(dates[index - 1], dates[index])
            if gap == 1:
                current += 1
                longest = max(longest, current)
            elif gap > 1:
                current = 1
        return longest

    def _streak_ending_at(self, habit_id: str, end_date: date) -> int:
        streak = 0
        cursor = start_of_day(end_date)
        if not self.is_completed(habit_id, cursor):
            cursor = cursor - timedelta(days=1)
        while self.is_completed(habit_id, cursor):
            streak += 1
            cursor = cursor - timedelta(days=1)
        return streak

    def heatmap_dates(self) -> list[list[date]]:
        """53 week columns x 7 weekday rows — matches HeatmapView.swift."""
        today = date.today()
        grid_end_week_start = start_of_week(today, self.week_starts_on_sunday)
        grid_start = grid_end_week_start - timedelta(days=(WEEK_COUNT - 1) * DAY_COUNT)
        grid: list[list[date]] = []
        for week_index in range(WEEK_COUNT):
            column: list[date] = []
            for day_index in range(DAY_COUNT):
                column.append(grid_start + timedelta(days=week_index * DAY_COUNT + day_index))
            grid.append(column)
        return grid


# --- Terminal output ---


def print_streaks(store: HabitStore, habit: Habit, action: str | None = None) -> None:
    current = store.current_streak(habit.id)
    longest = store.longest_streak(habit.id)
    done_today = store.is_completed(habit.id, date.today())
    prefix = f"[{action}] " if action else ""
    line = (
        f"{prefix}{habit.name} | current streak: {current} | longest: {longest} | "
        f"today: {'done' if done_today else 'not done'}"
    )
    print(line, flush=True)


# --- Tkinter heatmap (HeatmapView.swift) ---


class HeatmapApp:
    CELL = 14
    GAP = 3
    PAD = 12

    def __init__(self, store: HabitStore) -> None:
        self.store = store
        self.habit = store.data.habits[0] if store.data.habits else None
        self.cells: dict[date, tk.Canvas] = {}
        self.grid_dates = store.heatmap_dates()

        self.root = tk.Tk()
        self.root.title("Habit Tracker Preview")
        self.root.configure(bg="#1c1c1e")

        if not self.habit:
            tk.Label(self.root, text="No habits in habits.json", fg="white", bg="#1c1c1e").pack(padx=20, pady=20)
            return

        header_font = tkfont.Font(family="Helvetica", size=13, weight="bold")
        sub_font = tkfont.Font(family="Helvetica", size=10)

        header = tk.Frame(self.root, bg="#1c1c1e")
        header.pack(fill="x", padx=self.PAD, pady=(self.PAD, 6))
        tk.Label(
            header,
            text=self.habit.name,
            fg="white",
            bg="#1c1c1e",
            font=header_font,
            anchor="w",
        ).pack(fill="x")
        self.status_label = tk.Label(
            header,
            text="",
            fg="#8e8e93",
            bg="#1c1c1e",
            font=sub_font,
            anchor="w",
        )
        self.status_label.pack(fill="x", pady=(4, 0))

        legend = tk.Frame(self.root, bg="#1c1c1e")
        legend.pack(fill="x", padx=self.PAD, pady=(0, 6))
        tk.Label(legend, text="Tap a day to toggle. Future days are disabled.", fg="#8e8e93", bg="#1c1c1e", font=sub_font).pack(anchor="w")

        canvas_frame = tk.Frame(self.root, bg="#1c1c1e")
        canvas_frame.pack(fill="both", expand=True)

        width = WEEK_COUNT * (self.CELL + self.GAP) + self.PAD * 2
        height = DAY_COUNT * (self.CELL + self.GAP) + self.PAD * 2
        self.canvas = tk.Canvas(
            canvas_frame,
            width=min(width, 1100),
            height=height,
            bg="#1c1c1e",
            highlightthickness=0,
        )
        h_scroll = tk.Scrollbar(canvas_frame, orient="horizontal", command=self.canvas.xview)
        self.canvas.configure(xscrollcommand=h_scroll.set)
        self.canvas.pack(side="top", fill="x", expand=False)
        h_scroll.pack(side="bottom", fill="x")

        inner = tk.Frame(self.canvas, bg="#1c1c1e")
        self.canvas.create_window((0, 0), window=inner, anchor="nw")
        inner.bind("<Configure>", lambda _e: self.canvas.configure(scrollregion=self.canvas.bbox("all")))

        self._build_grid(inner)
        self._scroll_to_today()
        self.refresh(action="loaded")

        self.root.protocol("WM_DELETE_WINDOW", self.root.destroy)

    def _build_grid(self, parent: tk.Frame) -> None:
        assert self.habit is not None
        weekday_names = (
            ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
            if self.store.week_starts_on_sunday
            else ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        )

        label_col = tk.Frame(parent, bg="#1c1c1e")
        label_col.grid(row=0, column=0, padx=(self.PAD, 4), pady=self.PAD, sticky="n")
        tk.Label(label_col, text="", bg="#1c1c1e").grid(row=0, column=0)
        for row_index, name in enumerate(weekday_names):
            tk.Label(
                label_col,
                text=name,
                fg="#8e8e93",
                bg="#1c1c1e",
                font=("Helvetica", 8),
                width=3,
            ).grid(row=row_index + 1, column=0, pady=self.GAP // 2)

        grid_frame = tk.Frame(parent, bg="#1c1c1e")
        grid_frame.grid(row=0, column=1, padx=(0, self.PAD), pady=self.PAD, sticky="n")

        for week_index, column_dates in enumerate(self.grid_dates):
            week_col = tk.Frame(grid_frame, bg="#1c1c1e")
            week_col.grid(row=0, column=week_index, padx=(0, self.GAP))

            for day_index, day_value in enumerate(column_dates):
                cell = tk.Canvas(
                    week_col,
                    width=self.CELL,
                    height=self.CELL,
                    bg="#1c1c1e",
                    highlightthickness=0,
                    cursor="hand2",
                )
                cell.grid(row=day_index + 1, column=0, pady=self.GAP // 2)
                cell.bind("<Button-1>", lambda _e, d=day_value: self.on_cell_click(d))
                self.cells[day_value] = cell

    def _scroll_to_today(self) -> None:
        self.root.update_idletasks()
        self.canvas.xview_moveto(max(0.0, (WEEK_COUNT - 8) / WEEK_COUNT))

    def _cell_colors(self, day_value: date) -> tuple[str, str]:
        assert self.habit is not None
        today = date.today()
        accent = self.habit.color_hex
        if day_value > today:
            return ("#3a3a3c", "#3a3a3c")
        if self.store.is_completed(self.habit.id, day_value):
            return (accent, accent)
        return ("#3a3a3c", "#48484a")

    def refresh(self, action: str | None = None) -> None:
        assert self.habit is not None
        today = date.today()
        for day_value, cell in self.cells.items():
            fill, outline = self._cell_colors(day_value)
            cell.delete("all")
            opacity = 0.35 if day_value > today else 1.0
            display_fill = blend(fill, 1 - opacity) if day_value > today else fill
            cell.create_rectangle(
                1,
                1,
                self.CELL - 1,
                self.CELL - 1,
                fill=display_fill,
                outline=outline,
                width=1,
            )
            if day_value == today:
                cell.create_rectangle(
                    0,
                    0,
                    self.CELL,
                    self.CELL,
                    outline="#ffffff",
                    width=1,
                )

        current = self.store.current_streak(self.habit.id)
        longest = self.store.longest_streak(self.habit.id)
        self.status_label.config(text=f"Current streak: {current} days  |  Longest: {longest} days")
        print_streaks(self.store, self.habit, action=action)

    def on_cell_click(self, day_value: date) -> None:
        assert self.habit is not None
        if day_value > date.today():
            print_streaks(self.store, self.habit, action="ignored future day")
            return
        was_done = self.store.is_completed(self.habit.id, day_value)
        self.store.toggle_completion(self.habit.id, day_value)
        verb = "unchecked" if was_done else "checked"
        self.refresh(action=f"{verb} {day_value.isoformat()}")

    def run(self) -> None:
        if self.habit:
            print(f"Using {DATA_FILE}", flush=True)
            print("Streak updates will appear below as you click the grid.\n", flush=True)
        self.root.mainloop()


def main() -> int:
    store = HabitStore()
    if not store.data.habits:
        print("habits.json has no habits. Add one or delete the file to regenerate mock data.", file=sys.stderr)
        return 1
    app = HeatmapApp(store)
    app.run()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
