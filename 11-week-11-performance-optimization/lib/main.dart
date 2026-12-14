import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'benchmark/benchmark_app.dart';
import 'config/app_config.dart';
import 'messaging/push_service.dart';
import 'providers/push_provider.dart';
import 'router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Integration test performa memakai aplikasi terpisah supaya hasil frame
  // tidak tercemar inisialisasi Firebase / secure storage.
  if (AppConfig.benchmarkMode) {
    runApp(const BenchmarkApp());
    return;
  }

  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    // Harus terdaftar sebelum runApp supaya pesan saat app tidak aktif
    // tertangani.
    registerBackgroundHandler();
    firebaseReady = true;
  } catch (error) {
    // Proyek demo bisa berjalan tanpa google-services.json. Fitur notifikasi
    // dilewati, tetapi halaman pengumuman tetap bisa dipakai dan diukur.
    debugPrint('Firebase tidak tersedia: $error');
  }

  final container = ProviderContainer();
  final router = container.read(routerProvider);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MyApp(),
    ),
  );

  // Deep link dari notifikasi butuh router yang sudah terpasang.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    if (!firebaseReady) return;
    attachRouter(router.go);
    listenOpened();
    await handleTerminated();
  });

  if (firebaseReady) {
    // FCM diinisialisasi setelah UI tampil supaya jaringan lambat tidak
    // memblokir startup.
    unawaited(_initPush(container));
  }
}

Future<void> _initPush(ProviderContainer container) async {
  try {
    await requestNotificationPermission();
    await initLocalNotifications();
    listenForeground();
    await initFcmToken(
      onToken: (token) async {
        container.read(fcmTokenProvider.notifier).setToken(token);
        // Endpoint backend kampus: POST /devices
        //   { "fcm_token": token, "platform": "android" }
      },
    );
  } catch (_) {
    // FCM tidak tersedia; aplikasi tetap berjalan tanpa notifikasi.
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Campus Notify',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
