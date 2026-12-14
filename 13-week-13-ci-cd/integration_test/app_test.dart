import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:week12_pengujian_dan_jaminan_kualitas/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('pengguna dapat menambahkan tugas', (tester) async {
    // Arrange
    app.main();
    await tester.pumpAndSettle();
    expect(find.text('Daftar tugas'), findsOneWidget);

    // Act
    await tester.enterText(
      find.byKey(const Key('task-title-field')),
      'Tugas integrasi',
    );
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('Tugas integrasi'), findsOneWidget);
    expect(find.byKey(const Key('task-empty-state')), findsNothing);
  });
}
