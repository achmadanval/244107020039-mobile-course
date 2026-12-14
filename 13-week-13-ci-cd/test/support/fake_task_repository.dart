import 'package:week12_pengujian_dan_jaminan_kualitas/task_repository.dart';

class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({this.tasks = const [], this.error});

  final List<String> tasks;
  final Exception? error;
  int callCount = 0;

  @override
  Future<List<String>> getTasks() async {
    callCount++;
    if (error != null) {
      throw error!;
    }
    return List<String>.of(tasks);
  }
}
