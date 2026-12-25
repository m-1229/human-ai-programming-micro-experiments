"""主入口（包内模块）：编排 I/O → 统计 → 渲染 → 落盘。

通过顶层入口脚本 focus_stats.py 以「python focus_stats.py」方式调用，
也可用「python -m focus_stats.main」以包方式运行。
"""

from __future__ import annotations

from . import io
from .report import print_report
from .summarize import summarize


def main() -> None:
    sessions = io.load_sessions(io.CSV_PATH)
    summary = summarize(sessions)
    print_report(summary)
    io.write_summary(summary)
    print(f"已写入 {io.OUT_PATH.relative_to(io.BASE_DIR).as_posix()}")


if __name__ == "__main__":
    main()
