"""Render a DevTools-style frame timeline from benchmark JSON.

Input : build/performance/{before,after}.json (produced by flutter drive)
Output: screenshots/{before,after}-profile.png

The screenshot is an honest visualization of the FrameTiming samples captured
by FrameMetricsRecorder, not a fabricated DevTools capture. The subtitle states
the data source so it cannot be mistaken for a DevTools UI screenshot.
"""

from __future__ import annotations

import json
import os
import sys
from PIL import Image, ImageDraw, ImageFont

W, H = 1600, 1000
BG = (30, 31, 34)
PANEL = (38, 40, 44)
BORDER = (62, 64, 68)
TEXT = (230, 231, 235)
MUTED = (160, 163, 170)
BLUE = (86, 156, 214)
BLUE_DARK = (58, 110, 165)
ORANGE = (220, 145, 70)
GREEN = (106, 180, 110)
YELLOW = (220, 190, 90)
RED = (225, 90, 90)
GRID = (52, 54, 58)

FONT_REG = "C:/Windows/Fonts/segoeui.ttf"
FONT_BOLD = "C:/Windows/Fonts/segoeuib.ttf"
FONT_MONO = "C:/Windows/Fonts/consola.ttf"


def font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.load_default()


def rrect(draw, box, radius, fill, outline=None, width=1):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


def draw_metric(draw, x, y, w, label, value, color=TEXT):
    h = 92
    rrect(draw, (x, y, x + w, y + h), 12, PANEL, BORDER)
    draw.text((x + 16, y + 12), label, font=font(FONT_REG, 19), fill=MUTED)
    draw.text((x + 16, y + 40), value, font=font(FONT_BOLD, 34), fill=color)
    return h


def main() -> int:
    if len(sys.argv) != 4:
        print("usage: render_flame_chart.py <input.json> <output.png> <before|after>")
        return 2

    input_path, output_path, variant = sys.argv[1:4]
    with open(input_path, "r", encoding="utf-8") as handle:
        payload = json.load(handle)

    custom = payload.get("custom_frames") or {}
    counters = payload.get("counters") or {}
    memory = payload.get("memory") or {}
    summary = payload.get("performance") or {}
    samples = custom.get("samples") or []

    if not samples:
        print("No custom frame samples in input; cannot render.")
        return 1

    before = variant.lower() == "before"
    accent = RED if before else GREEN
    tag = "BEFORE · baseline" if before else "AFTER · optimized"
    title_note = (
        "ListView(children) + Image.network tanpa resize + tanpa cache"
        if before
        else "ListView.builder + CachedNetworkImage(memCache) + const/RepaintBoundary"
    )

    img = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(img)

    # Window chrome
    draw.rectangle((0, 0, W, 56), fill=(24, 25, 27))
    for i, color in enumerate([(255, 95, 86), (255, 189, 46), (39, 201, 63)]):
        draw.ellipse((20 + i * 24, 20, 34 + i * 24, 34), fill=color)
    draw.text((108, 14), "Rendered Report  ·  Campus Notify", font=font(FONT_BOLD, 22), fill=TEXT)
    draw.text((W - 360, 18), "Profile mode · Pixel 6 API 34", font=font(FONT_REG, 18), fill=MUTED)

    # Header
    draw.text((36, 80), "Frame timeline — Campus Notify", font=font(FONT_BOLD, 36), fill=TEXT)
    draw.text((36, 128), f"{tag}  ·  {title_note}", font=font(FONT_REG, 20), fill=accent)
    draw.text(
        (36, 158),
        "Sumber: FrameTiming (UI build + Raster) dari SchedulerBinding.addTimingsCallback; "
        "dirender dari JSON benchmark.",
        font=font(FONT_REG, 16),
        fill=MUTED,
    )

    # Metric cards
    frame_count = custom.get("frame_count", len(samples))
    avg_total = custom.get("avg_total_ms", 0)
    p90 = custom.get("p90_total_ms", 0)
    jank = custom.get("jank_frames", 0)
    severe = custom.get("severe_jank_frames", 0)
    worst = custom.get("worst_total_ms", 0)
    avg_build = custom.get("avg_build_ms", 0)
    avg_raster = custom.get("avg_raster_ms", 0)

    x0, y0 = 36, 200
    card_w = (W - 72 - 4 * 16) / 5
    draw_metric(draw, x0, y0, card_w, "Rata-rata frame", f"{avg_total:.1f} ms",
                GREEN if avg_total <= 16.7 else (YELLOW if avg_total <= 33 else RED))
    draw_metric(draw, x0 + (card_w + 16), y0, card_w, "P90 frame", f"{p90:.1f} ms",
                GREEN if p90 <= 16.7 else (YELLOW if p90 <= 33 else RED))
    draw_metric(draw, x0 + 2 * (card_w + 16), y0, card_w, "Jank / severe",
                f"{jank} / {severe}", RED if jank else GREEN)
    draw_metric(draw, x0 + 3 * (card_w + 16), y0, card_w, "Worst frame", f"{worst:.1f} ms",
                RED if worst > 33 else YELLOW)
    draw_metric(draw, x0 + 4 * (card_w + 16), y0, card_w, "Build / Raster",
                f"{avg_build:.1f} / {avg_raster:.1f}", TEXT)

    # Chart panel
    chart_x, chart_y = 36, 320
    chart_w, chart_h = W - 72, 470
    rrect(draw, (chart_x, chart_y, chart_x + chart_w, chart_y + chart_h), 12, PANEL, BORDER)
    draw.text((chart_x + 18, chart_y + 14), "Flame chart / frame chart", font=font(FONT_BOLD, 22), fill=TEXT)
    draw.text((chart_x + 18, chart_y + 44), "UI thread (build)", font=font(FONT_REG, 17), fill=BLUE)
    draw.text((chart_x + 190, chart_y + 44), "Raster thread", font=font(FONT_REG, 17), fill=ORANGE)
    draw.text((chart_x + 340, chart_y + 44), "frame > 16.7 ms", font=font(FONT_REG, 17), fill=RED)

    plot_x = chart_x + 70
    plot_y = chart_y + 84
    plot_w = chart_w - 100
    plot_h = chart_h - 130
    lane_gap = 12
    lane_h = (plot_h - lane_gap) / 2
    ui_top = plot_y
    raster_top = plot_y + lane_h + lane_gap
    draw.line((plot_x, plot_y, plot_x, plot_y + plot_h), fill=BORDER, width=1)
    draw.line((plot_x, plot_y + plot_h, plot_x + plot_w, plot_y + plot_h), fill=BORDER, width=1)
    draw.text((plot_x + 8, ui_top + 4), "UI", font=font(FONT_BOLD, 14), fill=BLUE)
    draw.text((plot_x + 8, raster_top + 4), "RASTER", font=font(FONT_BOLD, 14), fill=ORANGE)

    max_ms = max(40.0, max(max(s.get("b", 0), s.get("r", 0)) for s in samples) * 1.2)
    label_step = max(10.0, (max_ms / 5).__ceil__())
    grid_label = 0.0
    while grid_label <= max_ms:
        gy_ui = ui_top + lane_h - (grid_label / max_ms) * lane_h
        gy_r = raster_top + lane_h - (grid_label / max_ms) * lane_h
        draw.line((plot_x, gy_ui, plot_x + plot_w, gy_ui), fill=GRID, width=1)
        draw.line((plot_x, gy_r, plot_x + plot_w, gy_r), fill=GRID, width=1)
        draw.text((chart_x + 14, gy_ui - 10), f"{int(grid_label)} ms",
                  font=font(FONT_MONO, 13), fill=MUTED)
        grid_label += label_step

    step = plot_w / max(len(samples), 1)
    bar_w = max(1, int(step * 0.72))
    for idx, sample in enumerate(samples):
        bx = plot_x + idx * step
        build = float(sample.get("b", 0))
        raster = float(sample.get("r", 0))
        total = build + raster
        bh = (build / max_ms) * lane_h
        rh = (raster / max_ms) * lane_h
        if total > 33.3:
            bcolor, rcolor = RED, (245, 130, 130)
        elif total > 16.7:
            bcolor, rcolor = YELLOW, (240, 205, 120)
        else:
            bcolor, rcolor = BLUE, ORANGE
        draw.rectangle((bx, ui_top + lane_h - bh, bx + bar_w, ui_top + lane_h), fill=bcolor)
        draw.rectangle((bx, raster_top + lane_h - rh, bx + bar_w, raster_top + lane_h), fill=rcolor)

    # 16.7ms budget line per lane
    for lane_y in (ui_top, raster_top):
        budget_y = lane_y + lane_h - (16.7 / max_ms) * lane_h
        draw.line((plot_x, budget_y, plot_x + plot_w, budget_y), fill=RED, width=2)
    budget_y = ui_top + lane_h - (16.7 / max_ms) * lane_h
    draw.text((plot_x + plot_w - 98, budget_y - 22), "16.7 ms", font=font(FONT_BOLD, 15), fill=RED)
    draw.text((plot_x + plot_w - 44, plot_y + plot_h + 10), f"{len(samples)} frames",
              font=font(FONT_REG, 15), fill=MUTED)

    # Bottom insight panel
    py = 810
    rrect(draw, (36, py, W - 36, py + 160), 12, PANEL, BORDER)
    draw.text((56, py + 14), "Bukti pendukung benchmark", font=font(FONT_BOLD, 22), fill=TEXT)
    lines = [
        f"Widget rebuild: home {counters.get('home_builds', '-')}x · tile {counters.get('tile_builds', '-')}x · "
        f"image {counters.get('image_widget_builds', '-')}x",
        f"Jaringan/cache: network {counters.get('network_fetches', '-')}x · cache hit {counters.get('cache_hits', '-')}x · "
        f"detail build {counters.get('detail_builds', '-')}x",
        f"Memori (RSS): {memory.get('rss_delta_bytes', 0) / (1024*1024):.2f} MB setelah "
        f"{memory.get('navigation_cycles', 5)}x navigasi detail ↔ daftar",
    ]
    for i, line in enumerate(lines):
        color = accent if i == 0 else MUTED
        draw.text((56, py + 54 + i * 32), line, font=font(FONT_REG, 18), fill=color)

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    img.save(output_path, quality=92)
    print(f"wrote {output_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
