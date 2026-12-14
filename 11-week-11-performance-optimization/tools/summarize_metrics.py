"""Summarize before/after benchmark JSON and patch report placeholders."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def load(path: Path) -> dict:
    with path.open("r", encoding="utf-8") as handle:
        return json.load(handle)


def _summary_text(frames: dict, counters: dict, memory: dict) -> str:
    return (
        f"frames          : {frames['frame_count']}\n"
        f"avg build/raster: {frames['avg_build_ms']:.2f} / {frames['avg_raster_ms']:.2f} ms\n"
        f"avg / p90 / p99 : {frames['avg_total_ms']:.2f} / {frames['p90_total_ms']:.2f} / "
        f"{frames['p99_total_ms']:.2f} ms\n"
        f"jank / severe   : {frames['jank_frames']} / {frames['severe_jank_frames']}\n"
        f"tile builds     : {counters['tile_builds']}\n"
        f"home builds     : {counters['home_builds']}\n"
        f"network / cache : {counters['network_fetches']} / {counters['cache_hits']}\n"
        f"RSS delta       : {mb(memory['rss_delta_bytes'])}"
    )


def pct(before: float, after: float) -> str:
    if before == 0:
        return "n/a"
    change = (after - before) / before * 100
    sign = "+" if change > 0 else ""
    return f"{sign}{change:.1f}%"


def ms(value: float) -> str:
    return f"{value:.2f}"


def mb(value: float) -> str:
    return f"{value / (1024 * 1024):.2f} MB"


def main() -> int:
    base_dir = ROOT / "build" / "performance"
    archive_dir = ROOT / "benchmark-results"
    before_path = (archive_dir / "before.json") if (archive_dir / "before.json").exists() else (base_dir / "before.json")
    after_path = (archive_dir / "after.json") if (archive_dir / "after.json").exists() else (base_dir / "after.json")
    before = load(before_path)
    after = load(after_path)

    b = before["custom_frames"]
    a = after["custom_frames"]
    bc = before["counters"]
    ac = after["counters"]
    bm = before["memory"]
    am = after["memory"]

    values = {
        "M_FRAMES_BEFORE": str(b["frame_count"]),
        "M_FRAMES_AFTER": str(a["frame_count"]),
        "M_AVG_BEFORE": ms(b["avg_total_ms"]),
        "M_AVG_AFTER": ms(a["avg_total_ms"]),
        "M_AVG_DELTA": pct(b["avg_total_ms"], a["avg_total_ms"]),
        "M_P90_BEFORE": ms(b["p90_total_ms"]),
        "M_P90_AFTER": ms(a["p90_total_ms"]),
        "M_P90_DELTA": pct(b["p90_total_ms"], a["p90_total_ms"]),
        "M_P99_BEFORE": ms(b["p99_total_ms"]),
        "M_P99_AFTER": ms(a["p99_total_ms"]),
        "M_P99_DELTA": pct(b["p99_total_ms"], a["p99_total_ms"]),
        "M_WORST_BEFORE": ms(b["worst_total_ms"]),
        "M_WORST_AFTER": ms(a["worst_total_ms"]),
        "M_WORST_DELTA": pct(b["worst_total_ms"], a["worst_total_ms"]),
        "M_JANK_BEFORE": str(b["jank_frames"]),
        "M_JANK_AFTER": str(a["jank_frames"]),
        "M_JANK_DELTA": pct(b["jank_frames"], a["jank_frames"]),
        "M_SEV_BEFORE": str(b["severe_jank_frames"]),
        "M_SEV_AFTER": str(a["severe_jank_frames"]),
        "M_SEV_DELTA": pct(b["severe_jank_frames"], a["severe_jank_frames"]),
        "M_BUILD_BEFORE": ms(b["avg_build_ms"]),
        "M_BUILD_AFTER": ms(a["avg_build_ms"]),
        "M_BUILD_DELTA": pct(b["avg_build_ms"], a["avg_build_ms"]),
        "M_RASTER_BEFORE": ms(b["avg_raster_ms"]),
        "M_RASTER_AFTER": ms(a["avg_raster_ms"]),
        "M_RASTER_DELTA": pct(b["avg_raster_ms"], a["avg_raster_ms"]),
        "M_TILE_BEFORE": str(bc["tile_builds"]),
        "M_TILE_AFTER": str(ac["tile_builds"]),
        "M_TILE_DELTA": pct(bc["tile_builds"], ac["tile_builds"]),
        "M_HOME_BEFORE": str(bc["home_builds"]),
        "M_HOME_AFTER": str(ac["home_builds"]),
        "M_HOME_DELTA": pct(bc["home_builds"], ac["home_builds"]),
        "M_NET_BEFORE": str(bc["network_fetches"]),
        "M_NET_AFTER": str(ac["network_fetches"]),
        "M_NET_DELTA": pct(bc["network_fetches"], ac["network_fetches"]),
        "M_CACHE_BEFORE": str(bc["cache_hits"]),
        "M_CACHE_AFTER": str(ac["cache_hits"]),
        "M_CACHE_DELTA": "n/a" if bc["cache_hits"] == 0 else pct(bc["cache_hits"], ac["cache_hits"]),
        "M_RSS_BEFORE": mb(bm["rss_delta_bytes"]),
        "M_RSS_AFTER": mb(am["rss_delta_bytes"]),
        "M_RSS_DELTA": f"{mb(am['rss_delta_bytes'] - bm['rss_delta_bytes'])} vs baseline",
        "M_RSS_BEFORE_ABS": mb(bm["rss_before_bytes"]),
        "M_RSS_AFTER_ABS": mb(bm["rss_after_bytes"]),
        "M_RSS_AFTER_ABS_BEFORE": mb(am["rss_before_bytes"]),
        "M_RSS_AFTER_ABS_AFTER": mb(am["rss_after_bytes"]),
        "M_BASELINE_JSON": _summary_text(b, bc, bm),
        "M_AFTER_JSON": _summary_text(a, ac, am),
    }

    conclusion = (
        f"Rata-rata frame turun dari {values['M_AVG_BEFORE']} ms ke "
        f"{values['M_AVG_AFTER']} ms ({values['M_AVG_DELTA']}); jank turun dari "
        f"{values['M_JANK_BEFORE']} ke {values['M_JANK_AFTER']} frame. Tile build "
        f"turun dari {values['M_TILE_BEFORE']} ke {values['M_TILE_AFTER']}, dan "
        f"request jaringan turun dari {values['M_NET_BEFORE']} ke "
        f"{values['M_NET_AFTER']} dengan cache hit {values['M_CACHE_AFTER']}."
    )
    values["M_CONCLUSION"] = conclusion

    files = [
        ROOT / "README.md",
        ROOT / "docs" / "performance-report.md",
    ]
    for path in files:
        text = path.read_text(encoding="utf-8")
        for key, value in values.items():
            text = text.replace(f"<!--{key}-->", value)
        path.write_text(text, encoding="utf-8")
        print(f"patched {path.relative_to(ROOT)}")

    print(json.dumps({k: v for k, v in values.items() if not k.endswith("_JSON")}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
