import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../domain/entities/note.dart';
import '../../pages/widgets/note_tile.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  late final TextEditingController _searchController;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        ref.read(noteSearchQueryProvider.notifier).setQuery(value);
      }
    });
  }

  void _onSearchClear() {
    _debounceTimer?.cancel();
    _searchController.clear();
    ref.read(noteSearchQueryProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final currentQuery = ref.watch(noteSearchQueryProvider);
    if (_searchController.text != currentQuery && currentQuery.isEmpty) {
      _searchController.clear();
    }

    return Scaffold(
      appBar: _buildAppBar(context, ref),
      body: Column(
        children: [
          _SearchBar(
            controller: _searchController,
            currentQuery: currentQuery,
            onChanged: _onSearchChanged,
            onClear: _onSearchClear,
          ),
          const Expanded(child: _NotesBody()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _promptAddNote(context, ref),
        tooltip: 'Tambah catatan',
        child: const Icon(Icons.add),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, WidgetRef ref) {
    return AppBar(
      title: const Text('Catatan'),
      actions: [
        const DirtyBadge(),
        IconButton(
          icon: const Icon(Icons.cloud_sync_outlined),
          tooltip: 'Sinkronkan catatan',
          onPressed: () => _syncNow(context, ref),
        ),
        IconButton(
          icon: const Icon(Icons.article_outlined),
          tooltip: 'Postingan (cache-first)',
          onPressed: () => context.push('/posts'),
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Pengaturan',
          onPressed: () => context.push('/settings'),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.currentQuery,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String currentQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        key: const ValueKey('search_notes_field'),
        controller: controller,
        decoration: InputDecoration(
          hintText: 'Cari judul catatan...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: currentQuery.isNotEmpty
              ? IconButton(
                  key: const ValueKey('clear_search_button'),
                  icon: const Icon(Icons.clear),
                  tooltip: 'Hapus pencarian',
                  onPressed: onClear,
                )
              : null,
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

class _NotesBody extends ConsumerWidget {
  const _NotesBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(notesProvider);
    final currentQuery = ref.watch(noteSearchQueryProvider);

    return notesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ErrorView(message: '$error'),
      data: (notes) {
        if (notes.isEmpty) {
          if (currentQuery.trim().isNotEmpty) {
            return _EmptySearchView(query: currentQuery.trim());
          }
          return const _EmptyView();
        }
        return _NotesListView(notes: notes);
      },
    );
  }
}

class _NotesListView extends ConsumerWidget {
  const _NotesListView({required this.notes});

  final List<Note> notes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.separated(
      itemCount: notes.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final note = notes[index];
        return NoteTile(
          note: note,
          onTap: () => context.push('/note/${note.id}'),
          onDelete: () => ref.read(notesProvider.notifier).remove(note.id!),
        );
      },
    );
  }
}

class DirtyBadge extends ConsumerWidget {
  const DirtyBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dirty = ref.watch(dirtyCountProvider).value ?? 0;
    if (dirty == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Badge.count(
        count: dirty,
        backgroundColor: Colors.orange,
        child: const Icon(Icons.cloud_upload_outlined),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      key: ValueKey('empty_notes_state'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.note_alt_outlined, size: 48, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'Belum ada catatan. Tekan + untuk menambah.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _EmptySearchView extends StatelessWidget {
  const _EmptySearchView({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const ValueKey('empty_search_state'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_outlined, size: 56, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'Tidak ada catatan dengan judul "$query"',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'Coba gunakan kata kunci pencarian yang lain.',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(
              'Gagal memuat catatan:\n$message',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _promptAddNote(BuildContext context, WidgetRef ref) async {
  final controller = TextEditingController();
  final title = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Catatan baru'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Judul catatan'),
        onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          child: const Text('Simpan'),
        ),
      ],
    ),
  );

  final trimmed = title?.trim() ?? '';
  if (trimmed.isEmpty) return;
  await ref.read(notesProvider.notifier).add(title: trimmed);
}

Future<void> _syncNow(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);

  if (ref.read(forceOfflineProvider)) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Mode offline aktif — sync dilewati.')),
    );
    return;
  }

  messenger.showSnackBar(
    const SnackBar(
      content: Text('Menyinkronkan catatan...'),
      duration: Duration(seconds: 1),
    ),
  );

  final repo = ref.read(noteRepositoryProvider);
  final synced = await ref.read(syncServiceProvider).syncNotes(repo);
  ref.invalidate(dirtyCountProvider);
  ref.invalidate(notesProvider);

  if (context.mounted) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          synced == 0
              ? 'Semua catatan sudah tersinkron.'
              : '$synced catatan berhasil disinkronkan.',
        ),
      ),
    );
  }
}
