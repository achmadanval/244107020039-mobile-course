import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week12_pengujian_dan_jaminan_kualitas/task_list_page.dart';
import 'package:week12_pengujian_dan_jaminan_kualitas/task_repository.dart';
import 'package:week12_pengujian_dan_jaminan_kualitas/task_service.dart';

import 'support/fake_task_repository.dart';

class _PendingTaskRepository implements TaskRepository {
  final Completer<List<String>> completer = Completer<List<String>>();

  @override
  Future<List<String>> getTasks() => completer.future;
}

class _FailOnceTaskRepository implements TaskRepository {
  _FailOnceTaskRepository({required this.tasks});

  final List<String> tasks;
  int callCount = 0;

  @override
  Future<List<String>> getTasks() async {
    callCount++;
    if (callCount == 1) {
      throw Exception('gagal sementara');
    }
    return List<String>.of(tasks);
  }
}

Widget _buildApp(TaskRepository repository) {
  return MaterialApp(home: TaskListPage(service: TaskService(repository)));
}

void main() {
  testWidgets('menampilkan judul halaman dan keadaan data kosong', (
    tester,
  ) async {
    // Arrange
    await tester.pumpWidget(_buildApp(FakeTaskRepository()));

    // Act
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('Daftar tugas'), findsOneWidget);
    expect(find.byKey(const Key('task-title-field')), findsOneWidget);
    expect(find.byKey(const Key('save-task-button')), findsOneWidget);
    expect(find.byKey(const Key('task-empty-state')), findsOneWidget);
    expect(find.text('Belum ada tugas'), findsOneWidget);
  });

  testWidgets('judul kosong menampilkan pesan error dan tidak menambah item', (
    tester,
  ) async {
    // Arrange
    await tester.pumpWidget(_buildApp(FakeTaskRepository()));
    await tester.pumpAndSettle();

    // Act
    await tester.enterText(find.byKey(const Key('task-title-field')), '');
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pump();

    // Assert
    expect(find.byKey(const Key('task-title-error')), findsOneWidget);
    expect(find.text('Judul tugas tidak boleh kosong'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
    expect(find.byKey(const Key('task-empty-state')), findsOneWidget);
  });

  testWidgets('input valid menambahkan tugas ke daftar', (tester) async {
    // Arrange
    await tester.pumpWidget(_buildApp(FakeTaskRepository()));
    await tester.pumpAndSettle();

    // Act
    await tester.enterText(
      find.byKey(const Key('task-title-field')),
      'Belajar Flutter',
    );
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('Belajar Flutter'), findsOneWidget);
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.byKey(const Key('task-empty-state')), findsNothing);
    expect(find.byKey(const Key('task-title-error')), findsNothing);

    final field = tester.widget<TextField>(
      find.byKey(const Key('task-title-field')),
    );
    expect(field.controller?.text, isEmpty);
  });

  testWidgets('menampilkan data awal dari repository', (tester) async {
    // Arrange
    final repository = FakeTaskRepository(tasks: ['Tugas A', 'Tugas B']);

    // Act
    await tester.pumpWidget(_buildApp(repository));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('Tugas A'), findsOneWidget);
    expect(find.text('Tugas B'), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.byKey(const Key('task-empty-state')), findsNothing);
  });

  testWidgets('menampilkan indikator loading saat data dimuat', (tester) async {
    // Arrange
    final repository = _PendingTaskRepository();

    // Act
    await tester.pumpWidget(_buildApp(repository));
    await tester.pump();

    // Assert
    expect(find.byKey(const Key('task-loading-indicator')), findsOneWidget);

    repository.completer.complete(<String>[]);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('task-loading-indicator')), findsNothing);
    expect(find.byKey(const Key('task-empty-state')), findsOneWidget);
  });

  testWidgets('tombol Coba lagi memuat ulang setelah error', (tester) async {
    // Arrange
    final repository = _FailOnceTaskRepository(tasks: ['Tugas pulih']);
    await tester.pumpWidget(_buildApp(repository));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('task-error-message')), findsOneWidget);

    // Act
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byKey(const Key('task-error-message')), findsNothing);
    expect(find.text('Tugas pulih'), findsOneWidget);
    expect(repository.callCount, 2);
  });

  testWidgets('aksi selesai pada keyboard menyimpan tugas', (tester) async {
    // Arrange
    await tester.pumpWidget(_buildApp(FakeTaskRepository()));
    await tester.pumpAndSettle();

    // Act
    await tester.enterText(
      find.byKey(const Key('task-title-field')),
      'Tugas lewat keyboard',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('Tugas lewat keyboard'), findsOneWidget);
    expect(find.byType(ListTile), findsOneWidget);
  });

  testWidgets('menampilkan pesan error ketika gagal memuat data', (
    tester,
  ) async {
    // Arrange
    final repository = FakeTaskRepository(
      error: Exception('server tidak dapat dihubungi'),
    );

    // Act
    await tester.pumpWidget(_buildApp(repository));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byKey(const Key('task-error-message')), findsOneWidget);
    expect(find.textContaining('Gagal memuat tugas'), findsOneWidget);
    expect(find.byKey(const Key('task-loading-indicator')), findsNothing);
    expect(find.byKey(const Key('task-empty-state')), findsNothing);
  });
}
