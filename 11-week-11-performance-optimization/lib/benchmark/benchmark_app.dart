import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';

import '../config/app_config.dart';
import '../pages/announcement_page.dart';
import '../pages/home_page.dart';
import '../pages/legacy_home_page.dart';
import '../routes.dart';

/// Entry point khusus integration test performa.
///
/// Tidak menyentuh Firebase, secure storage, atau login, sehingga skenario
/// scroll/navigasi bisa dijalankan berulang secara deterministik.
class BenchmarkApp extends StatelessWidget {
  const BenchmarkApp({super.key, this.overrides = const <Override>[]});

  final List<Override> overrides;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        title: 'Campus Notify Benchmark',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        routerConfig: _buildRouter(),
      ),
    );
  }

  GoRouter _buildRouter() {
    return GoRouter(
      initialLocation: AppRoute.home,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoute.home,
          builder: (_, _) => AppConfig.legacyUi
              ? const LegacyHomePage()
              : const HomePage(),
        ),
        GoRoute(
          path: AppRoute.announcementPattern,
          builder: (_, state) =>
              AnnouncementPage(id: state.pathParameters['id'] ?? ''),
        ),
      ],
    );
  }
}
