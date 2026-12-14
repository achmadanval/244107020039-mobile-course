import 'package:flutter_test/flutter_test.dart';
import 'package:week12_pengujian_dan_jaminan_kualitas/is_valid_task_title.dart';

void main() {
  group('isValidTaskTitle', () {
    test('menerima judul berisi teks', () {
      // Arrange
      const title = 'Belajar Flutter';

      // Act
      final result = isValidTaskTitle(title);

      // Assert
      expect(result, isTrue);
    });

    test('menolak string kosong', () {
      // Arrange
      const title = '';

      // Act
      final result = isValidTaskTitle(title);

      // Assert
      expect(result, isFalse);
    });

    test('menolak string yang hanya berisi spasi', () {
      // Arrange
      const title = '     ';

      // Act
      final result = isValidTaskTitle(title);

      // Assert
      expect(result, isFalse);
    });

    test('menolak string yang hanya berisi tab dan newline', () {
      // Arrange
      const title = '\t\n\t\n';

      // Act
      final result = isValidTaskTitle(title);

      // Assert
      expect(result, isFalse);
    });

    test('menerima teks dengan spasi di awal dan akhir', () {
      // Arrange
      const title = '   Kerjakan laporan   ';

      // Act
      final result = isValidTaskTitle(title);

      // Assert
      expect(result, isTrue);
    });

    test('menerima satu karakter sebagai nilai batas', () {
      // Arrange
      const title = 'A';

      // Act
      final result = isValidTaskTitle(title);

      // Assert
      expect(result, isTrue);
    });

    test('menerima teks panjang', () {
      // Arrange
      final title = 'Tugas panjang ' * 200;

      // Act
      final result = isValidTaskTitle(title);

      // Assert
      expect(result, isTrue);
      expect(title.length, greaterThan(1000));
    });
  });
}
