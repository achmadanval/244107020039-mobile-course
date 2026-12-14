import 'task_repository.dart';

class InMemoryTaskRepository implements TaskRepository {
  InMemoryTaskRepository([List<String> initialTasks = const []])
    : _tasks = List<String>.of(initialTasks);

  final List<String> _tasks;

  @override
  Future<List<String>> getTasks() async {
    return List<String>.of(_tasks);
  }
}
