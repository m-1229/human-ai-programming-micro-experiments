"""纯统计模块：不依赖任何第三方库，也不碰文件系统。

从原 focus_stats.py 提取 summarize 逻辑，保持输出字段契约与排序口径完全不变。
"""

from __future__ import annotations

from collections import defaultdict

MIN_FOCUS_MINUTES = 5


def summarize(sessions: list[dict], threshold: int = MIN_FOCUS_MINUTES) -> dict:
    """按阈值过滤并汇总，返回与重构前完全一致的字典结构。

    字段契约（见 week01 README「输出契约」）：
    threshold_minutes / sessions / excluded_sessions / total_minutes /
    average_minutes / by_tag（分钟降序、同值标签名升序）/ by_date（日期升序）。
    """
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
