#!/usr/bin/env python3
"""学习专注时长统计脚本（同伴交接版：未附依赖声明与运行说明）。"""

from __future__ import annotations

import csv
import json
from collections import defaultdict
from pathlib import Path

from rich.console import Console
from rich.table import Table

BASE_DIR = Path(__file__).resolve().parent
CSV_PATH = BASE_DIR / "focus_log.csv"
OUT_PATH = BASE_DIR / "out" / "summary.json"
MIN_FOCUS_MINUTES = 5


def load_sessions(csv_path: Path) -> list[dict]:
    sessions = []
    with csv_path.open("r", encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            sessions.append(
                {
                    "date": row["date"].strip(),
                    "minutes": int(row["minutes"]),
                    "tag": row["tag"].strip(),
                }
            )
    return sessions


def summarize(sessions: list[dict], threshold: int = MIN_FOCUS_MINUTES) -> dict:
    valid = [s for s in sessions if s["minutes"] >= threshold]
    by_tag: dict[str, int] = defaultdict(int)
    by_date: dict[str, int] = defaultdict(int)
    for s in valid:
        by_tag[s["tag"]] += s["minutes"]
        by_date[s["date"]] += s["minutes"]
    total = sum(s["minutes"] for s in valid)
    return {
        "threshold_minutes": threshold,
        "sessions": len(valid),
        "excluded_sessions": len(sessions) - len(valid),
        "total_minutes": total,
        "average_minutes": round(total / len(valid), 1) if valid else 0.0,
        "by_tag": dict(sorted(by_tag.items(), key=lambda kv: (-kv[1], kv[0]))),
        "by_date": dict(sorted(by_date.items())),
    }


def print_report(summary: dict) -> None:
    console = Console()
    table = Table(title="专注时长统计（有效记录）")
    table.add_column("标签", style="cyan")
    table.add_column("分钟", justify="right", style="green")
    for tag, minutes in summary["by_tag"].items():
        table.add_row(tag, str(minutes))
    table.add_row("合计", str(summary["total_minutes"]))
    console.print(table)
    console.print(
        f"有效记录 {summary['sessions']} 条"
        f"（剔除 <{summary['threshold_minutes']} 分钟的 {summary['excluded_sessions']} 条），"
        f"总计 {summary['total_minutes']} 分钟，"
        f"平均 {summary['average_minutes']} 分钟/条。"
    )


def main() -> None:
    sessions = load_sessions(CSV_PATH)
    summary = summarize(sessions)
    print_report(summary)
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(
        json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print(f"已写入 {OUT_PATH.relative_to(BASE_DIR).as_posix()}")


if __name__ == "__main__":
    main()
