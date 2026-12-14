import 'dart:math' as math;

import 'package:flutter/scheduler.dart';

/// Satu frame yang diukur dari `SchedulerBinding.addTimingsCallback`.
class FrameSample {
  const FrameSample({
    required this.index,
    required this.buildMs,
    required this.rasterMs,
  });

  final int index;
  final double buildMs;
  final double rasterMs;

  double get totalMs => buildMs + rasterMs;
}

/// Ringkasan frame timing yang stabil untuk ditulis ke JSON.
class FrameMetricsSummary {
  const FrameMetricsSummary({
    required this.samples,
    required this.avgBuildMs,
    required this.avgRasterMs,
    required this.avgTotalMs,
    required this.p90TotalMs,
    required this.p99TotalMs,
    required this.worstTotalMs,
    required this.jankFrames,
    required this.severeJankFrames,
  });

  final List<FrameSample> samples;
  final double avgBuildMs;
  final double avgRasterMs;
  final double avgTotalMs;
  final double p90TotalMs;
  final double p99TotalMs;
  final double worstTotalMs;
  final int jankFrames;
  final int severeJankFrames;

  int get frameCount => samples.length;

  static const double frameBudgetMs = 1000 / 60;

  Map<String, Object?> toJson() => <String, Object?>{
    'frame_count': frameCount,
    'avg_build_ms': _round(avgBuildMs),
    'avg_raster_ms': _round(avgRasterMs),
    'avg_total_ms': _round(avgTotalMs),
    'p90_total_ms': _round(p90TotalMs),
    'p99_total_ms': _round(p99TotalMs),
    'worst_total_ms': _round(worstTotalMs),
    'jank_frames': jankFrames,
    'severe_jank_frames': severeJankFrames,
    'jank_ratio': frameCount == 0 ? 0 : _round(jankFrames / frameCount),
    'samples': samples
        .map(
          (sample) => <String, Object?>{
            'i': sample.index,
            'b': _round(sample.buildMs),
            'r': _round(sample.rasterMs),
          },
        )
        .toList(growable: false),
  };

  static double _round(double value) =>
      double.parse(value.toStringAsFixed(3));

  static FrameMetricsSummary fromTimings(List<FrameTiming> timings) {
    final samples = <FrameSample>[];
    for (var index = 0; index < timings.length; index++) {
      final timing = timings[index];
      samples.add(
        FrameSample(
          index: index,
          buildMs: timing.buildDuration.inMicroseconds / 1000,
          rasterMs: timing.rasterDuration.inMicroseconds / 1000,
        ),
      );
    }

    if (samples.isEmpty) {
      return const FrameMetricsSummary(
        samples: <FrameSample>[],
        avgBuildMs: 0,
        avgRasterMs: 0,
        avgTotalMs: 0,
        p90TotalMs: 0,
        p99TotalMs: 0,
        worstTotalMs: 0,
        jankFrames: 0,
        severeJankFrames: 0,
      );
    }

    double average(Iterable<double> values) =>
        values.reduce((a, b) => a + b) / values.length;

    final totals = samples.map((sample) => sample.totalMs).toList()
      ..sort();
    final jank = samples.where((s) => s.totalMs > frameBudgetMs).length;
    final severe = samples.where((s) => s.totalMs > frameBudgetMs * 2).length;

    return FrameMetricsSummary(
      samples: List<FrameSample>.unmodifiable(samples),
      avgBuildMs: average(samples.map((s) => s.buildMs)),
      avgRasterMs: average(samples.map((s) => s.rasterMs)),
      avgTotalMs: average(totals),
      p90TotalMs: _percentile(totals, 0.90),
      p99TotalMs: _percentile(totals, 0.99),
      worstTotalMs: totals.last,
      jankFrames: jank,
      severeJankFrames: severe,
    );
  }

  static double _percentile(List<double> sorted, double percentile) {
    if (sorted.isEmpty) return 0;
    final position = ((sorted.length - 1) * percentile).round();
    return sorted[math.min(position, sorted.length - 1)];
  }
}

/// Merekam frame selama skenario benchmark berjalan.
///
/// Pemakaian:
/// ```dart
/// final recorder = FrameMetricsRecorder()..start();
/// await runScenario();
/// final summary = await recorder.stop();
/// ```
class FrameMetricsRecorder {
  final List<FrameTiming> _timings = <FrameTiming>[];
  bool _active = false;

  bool get isRecording => _active;

  void start() {
    if (_active) return;
    _timings.clear();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _active = true;
  }

  void _onTimings(List<FrameTiming> timings) => _timings.addAll(timings);

  Future<FrameMetricsSummary> stop({
    Duration flushDelay = const Duration(milliseconds: 700),
  }) async {
    // Engine membatch FrameTiming; beri waktu agar batch terakhir terkirim.
    await Future<void>.delayed(flushDelay);
    _detach();
    return FrameMetricsSummary.fromTimings(List<FrameTiming>.of(_timings));
  }

  void dispose() => _detach();

  void _detach() {
    if (!_active) return;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _active = false;
  }
}
