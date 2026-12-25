"""渲染模块：用纯标准库替代 rich，输出等价表格与汇总行。

重构目标：消除 heavy 的第三方依赖（rich），保持终端关键文案不变，
使 test_05 断言的 token（有效记录 8 条 / 总计 265 分钟 / 平均 33.1 分钟/条 / 编程）
依然成立。表格用等宽对齐 + 简单框线替代 rich.Table。
"""

from __future__ import annotations

_TAGS_WIDTH = 8  # 中文标签列宽（按显示宽度对齐，此处标签均为 2 个中文字符）


def _display_width(text: str) -> int:
    """估算显示宽度：中文按 2 列、其余按 1 列。"""
    return sum(2 if ord(ch) > 127 else 1 for ch in text)


def _pad(text: str, width: int) -> str:
    return text + " " * max(0, width - _display_width(text))


def print_report(summary: dict) -> None:
    """打印标签/分钟表格 + 汇总行，文案与重构前等价。"""
    rows = list(summary["by_tag"].items())
    # 列宽：标签列取固定 8，分钟列取内容最大宽度
    minutes_width = max(
        [len(str(v)) for _, v in rows] + [len(str(summary["total_minutes"]))] + [2]
    )
    total_width = _TAGS_WIDTH + 3 + minutes_width + 4

    sep = "+" + "-" * (_TAGS_WIDTH + 2) + "+" + "-" * (minutes_width + 2) + "+"
    print(" 专注时长统计  ".center(total_width))
    print(sep)
    print(f"| {_pad('标签', _TAGS_WIDTH)} | {_pad('分钟', minutes_width)} |")
    print(sep)
    for tag, minutes in rows:
        print(f"| {_pad(tag, _TAGS_WIDTH)} | {_pad(str(minutes), minutes_width)} |")
    print(sep)
    print(f"| {_pad('合计', _TAGS_WIDTH)} | {_pad(str(summary['total_minutes']), minutes_width)} |")
    print(sep)

    print(
        f"有效记录 {summary['sessions']} 条"
        f"（剔除 <{summary['threshold_minutes']} 分钟的 {summary['excluded_sessions']} 条），"
        f"总计 {summary['total_minutes']} 分钟，"
        f"平均 {summary['average_minutes']} 分钟/条。"
    )
