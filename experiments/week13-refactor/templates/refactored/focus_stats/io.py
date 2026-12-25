"""I/O 模块：CSV 加载与 JSON 落盘。

从原 focus_stats.py 提取出与文件系统打交道的职责，与业务统计解耦。
"""

from __future__ import annotations

import csv
import json
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
CSV_PATH = BASE_DIR / "focus_log.csv"
OUT_PATH = BASE_DIR / "out" / "summary.json"


def load_sessions(csv_path: Path) -> list[dict]:
    """读取专注日志 CSV，返回 [{"date","minutes","tag"}, ...]。

    相比原实现新增容错：跳过空行，minutes 无法解析时跳过并提示，
    避免脏数据直接抛异常中断整个统计。
    """
    sessions: list[dict] = []
    with csv_path.open("r", encoding="utf-8", newline="") as f:
        for lineno, row in enumerate(csv.DictReader(f), start=2):
            if not row or all(v is None or v == "" for v in row.values()):
                continue  # 跳过空行
            try:
                minutes = int(row["minutes"])
            except (KeyError, ValueError):
                print(f"[跳过] 第 {lineno} 行 minutes 无法解析：{row!r}")
                continue
            sessions.append(
                {
                    "date": row["date"].strip(),
                    "minutes": minutes,
                    "tag": row["tag"].strip(),
                }
            )
    return sessions


def write_summary(summary: dict, out_path: Path = OUT_PATH) -> None:
    """把汇总结果写为 JSON。"""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(
        json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8"
    )
