#!/usr/bin/env python3
"""focus_stats 重构版顶层入口脚本。

用法：python focus_stats.py
（对等替换原 peer-handoff/focus_stats.py，行为不变，但去掉 rich 依赖、按模块拆分。）
"""

from __future__ import annotations

from focus_stats.main import main

if __name__ == "__main__":
    main()
