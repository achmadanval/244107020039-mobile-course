import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week12_pengujian_dan_jaminan_kualitas/task_list_page.dart';
import 'package:week12_pengujian_dan_jaminan_kualitas/task_service.dart';

import 'support/fake_task_repository.dart';

void main() {
  testWidgets('judul hanya spasi ditolak dan tidak masuk daftar', (
    tester,
  ) async {
    // Arrange
    await tester.pumpWidget(
      MaterialApp(
        home: TaskListPage(service: TaskService(FakeTaskRepository())),
      ),
    );
    await tester.pumpAndSettle();

    // Act
    await tester.enterText(find.byKey(const Key('task-title-field')), '    ');
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byKey(const Key('task-title-error')), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
    expect(find.byKey(const Key('task-empty-state')), findsOneWidget);
  });
}
