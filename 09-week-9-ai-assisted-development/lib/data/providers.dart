import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../presentation/providers/notes_providers.dart';
import 'api_client.dart';
import 'models/post.dart';
import 'prefs.dart';
import 'repositories/post_repository.dart';
import 'sync.dart';

// Re-export presentation providers untuk fitur Notes
export '../presentation/providers/notes_providers.dart';

final prefsRepositoryProvider = Provider((ref) => PrefsRepository());

final syncServiceProvider = Provider((ref) => SyncService());

final dioProvider = Provider<Dio>((ref) => createDio());

final postRepositoryProvider = Provider<PostRepository>(
  (ref) => PostRepository(ref.watch(dioProvider)),
);

final darkModeProvider =
    AsyncNotifierProvider<DarkModeNotifier, bool>(DarkModeNotifier.new);

class DarkModeNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(prefsRepositoryProvider).getDarkMode();

  Future<void> toggle() async {
    final next = !(state.value ?? false);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(prefsRepositoryProvider).setDarkMode(next);
      return next;
    });
  }
}

final lastOpenedProvider = FutureProvider<String?>((ref) {
  return ref.watch(prefsRepositoryProvider).getLastOpened();
});

final forceOfflineProvider =
    NotifierProvider<ForceOfflineNotifier, bool>(ForceOfflineNotifier.new);

class ForceOfflineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;

  void toggle() => state = !state;
}

final postsProvider =
    AsyncNotifierProvider<PostsNotifier, List<Post>>(PostsNotifier.new);

class PostsNotifier extends AsyncNotifier<List<Post>> {
  @override
  Future<List<Post>> build() async {
    final sync = ref.watch(syncServiceProvider);
    // 1. Segera kembalikan cache agar UI tidak blank saat offline.
    final cached = await sync.readCachedPosts();
    // 2. Di background: fetch Dio -> simpan ke cached_posts -> refresh state.
    unawaited(_refreshInBackground(sync));
    return cached;
  }

  Future<void> _refreshInBackground(SyncService sync) async {
    if (ref.read(forceOfflineProvider)) return;
    try {
      final posts = await ref.read(postRepositoryProvider).fetchPosts();
      await sync.cachePosts(posts);
      if (!ref.mounted) return;
      state = AsyncData(posts);
    } catch (_) {
      // Jaringan gagal: pertahankan cache yang sudah ditampilkan.
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final posts = await ref.read(postRepositoryProvider).fetchPosts();
      await ref.read(syncServiceProvider).cachePosts(posts);
      return posts;
    });
  }
}
