import 'package:flutter_test/flutter_test.dart';

import 'package:campus_notify/perf/frame_metrics.dart';
import 'package:campus_notify/routes.dart';

void main() {
  test('routeFromMessage memprioritaskan route eksplisit', () {
    expect(routeFromMessage(<String, dynamic>{}), '/');
    expect(
      routeFromMessage(<String, dynamic>{'route': '/pengumuman/3'}),
      '/pengumuman/3',
    );
    expect(
      routeFromMessage(<String, dynamic>{'id': '7'}),
      '/pengumuman/7',
    );
  });

  test('ringkasan frame menghitung rata-rata dan jank', () {
    const summary = FrameMetricsSummary(
      samples: <FrameSample>[
        FrameSample(index: 0, buildMs: 4, rasterMs: 4),
        FrameSample(index: 1, buildMs: 12, rasterMs: 10),
        FrameSample(index: 2, buildMs: 30, rasterMs: 20),
      ],
      avgBuildMs: 15.33,
      avgRasterMs: 11.33,
      avgTotalMs: 26.67,
      p90TotalMs: 50,
      p99TotalMs: 50,
      worstTotalMs: 50,
      jankFrames: 2,
      severeJankFrames: 1,
    );

    final json = summary.toJson();
    expect(json['frame_count'], 3);
    expect(json['jank_frames'], 2);
    expect(json['severe_jank_frames'], 1);
    expect(json['samples'], isA<List<Object?>>());
  });

  test('timing kosong menghasilkan ringkasan nol tanpa error', () {
    final summary = FrameMetricsSummary.fromTimings(const []);
    expect(summary.frameCount, 0);
    expect(summary.avgTotalMs, 0);
  });
}
