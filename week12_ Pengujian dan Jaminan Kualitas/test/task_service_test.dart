import 'package:flutter_test/flutter_test.dart';
import 'package:week12_pengujian_dan_jaminan_kualitas/task_service.dart';

import 'support/fake_task_repository.dart';

void main() {
  group('TaskService.loadTasks', () {
    test('meneruskan data dari repository', () async {
      // Arrange
      final repository = FakeTaskRepository(tasks: ['Belajar', 'Mengerjakan']);
      final service = TaskService(repository);

      // Act
      final result = await service.loadTasks();

      // Assert
      expect(result, ['Belajar', 'Mengerjakan']);
      expect(repository.callCount, 1);
    });

    test('mengembalikan daftar kosong ketika repository kosong', () async {
      // Arrange
      final repository = FakeTaskRepository();
      final service = TaskService(repository);

      // Act
      final result = await service.loadTasks();

      // Assert
      expect(result, isEmpty);
    });

    test('meneruskan error tanpa mengubahnya menjadi daftar kosong', () async {
      // Arrange
      final repository = FakeTaskRepository(
        error: Exception('gagal memuat data'),
      );
      final service = TaskService(repository);

      // Act & Assert
      await expectLater(service.loadTasks(), throwsA(isA<Exception>()));
      expect(repository.callCount, 1);
    });
  });
}
