# Benchmark Results

File di folder ini adalah data mentah hasil `flutter drive --profile` yang
dipakai untuk laporan:

| File | Run | Flag |
|---|---|---|
| `before.json` | Baseline | `--dart-define=LEGACY_UI=true` |
| `after.json` | Optimized | tanpa `LEGACY_UI` |

Skema utama:

```jsonc
{
  "performance": {
    // Ringkasan dari IntegrationTestWidgetsFlutterBinding.watchPerformance
    "frame_count": 0,
    "average_frame_build_time_millis": 0,
    "average_frame_rasterizer_time_millis": 0,
    "missed_frame_build_budget_count": 0
  },
  "custom_frames": {
    // Dari FrameMetricsRecorder (SchedulerBinding.addTimingsCallback)
    "frame_count": 0,
    "avg_build_ms": 0,
    "avg_raster_ms": 0,
    "avg_total_ms": 0,
    "p90_total_ms": 0,
    "p99_total_ms": 0,
    "jank_frames": 0,
    "severe_jank_frames": 0,
    "samples": [{"i": 0, "b": 0, "r": 0}]
  },
  "counters": {
    "home_builds": 0,
    "tile_builds": 0,
    "image_widget_builds": 0,
    "cache_hits": 0,
    "network_fetches": 0,
    "detail_builds": 0
  },
  "memory": {
    "rss_before_bytes": 0,
    "rss_after_bytes": 0,
    "rss_delta_bytes": 0,
    "navigation_cycles": 5
  }
}
```

`tools/summarize_metrics.py` membaca kedua file dan mengisi placeholder di
README/`docs/performance-report.md`. `tools/render_flame_chart.py` merender
screenshot from `custom_frames.samples`.
