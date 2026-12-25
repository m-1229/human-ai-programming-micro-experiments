"""重构版的最小验收测试。

复用 week01 原 test_acceptance.py 的 5 条断言（行为不变），
但指向重构后的模块入口 main.py。
运行方式（在 refactored/ 目录下，需先复制 focus_log.csv）：
    python -m unittest discover -s tests -v
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import unittest
from pathlib import Path

EXP_ROOT = Path(__file__).resolve().parents[1]  # refactored/
MAIN_SCRIPT = EXP_ROOT / "focus_stats.py"
PKG_DIR = EXP_ROOT / "focus_stats"
CSV_PATH = PKG_DIR / "focus_log.csv"
SUMMARY_PATH = PKG_DIR / "out" / "summary.json"
THRESHOLD = 5


def compute_expected_summary() -> dict:
    """独立计算期望汇总（与 week01 原测试一致）。"""
    import csv

    with CSV_PATH.open("r", encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    valid = [row for row in rows if int(row["minutes"]) >= THRESHOLD]
    by_tag: dict[str, int] = {}
    by_date: dict[str, int] = {}
    for row in valid:
        minutes = int(row["minutes"])
        by_tag[row["tag"]] = by_tag.get(row["tag"], 0) + minutes
        by_date[row["date"]] = by_date.get(row["date"], 0) + minutes
    total = sum(int(row["minutes"]) for row in valid)
    return {
        "threshold_minutes": THRESHOLD,
        "sessions": len(valid),
        "excluded_sessions": len(rows) - len(valid),
        "total_minutes": total,
        "average_minutes": round(total / len(valid), 1),
        "by_tag": dict(sorted(by_tag.items(), key=lambda kv: (-kv[1], kv[0]))),
        "by_date": dict(sorted(by_date.items())),
    }


class AcceptanceTest(unittest.TestCase):
    proc: subprocess.CompletedProcess
    summary: dict | None = None

    @classmethod
    def setUpClass(cls) -> None:
        env = {**os.environ, "PYTHONUTF8": "1", "PYTHONIOENCODING": "utf-8"}
        cls.proc = subprocess.run(
            [sys.executable, str(MAIN_SCRIPT)],
            cwd=str(EXP_ROOT),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            env=env,
        )
        if SUMMARY_PATH.exists():
            cls.summary = json.loads(SUMMARY_PATH.read_text(encoding="utf-8"))

    def test_01_script_exits_zero(self) -> None:
        self.assertEqual(self.proc.returncode, 0, msg=f"stderr:\n{self.proc.stderr}")

    def test_02_summary_json_written(self) -> None:
        self.assertTrue(SUMMARY_PATH.exists(), f"未生成：{SUMMARY_PATH}")
        self.assertIsNotNone(self.summary)

    def test_03_threshold_filters_short_sessions(self) -> None:
        self.assertIsNotNone(self.summary)
        self.assertEqual(self.summary["threshold_minutes"], THRESHOLD)
        self.assertEqual(self.summary["excluded_sessions"], 2)
        self.assertEqual(self.summary["sessions"], 8)

    def test_04_totals_match_source_csv(self) -> None:
        self.assertIsNotNone(self.summary)
        self.assertEqual(self.summary, compute_expected_summary())

    def test_05_console_output_shows_totals(self) -> None:
        out = self.proc.stdout
        for token in ["有效记录 8 条", "总计 265 分钟", "平均 33.1 分钟/条", "编程"]:
            self.assertIn(token, out, msg=f"缺少：{token}\n实际：\n{out}")


if __name__ == "__main__":
    unittest.main(verbosity=2)
