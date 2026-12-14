import 'package:flutter/material.dart';

import 'in_memory_task_repository.dart';
import 'task_list_page.dart';
import 'task_service.dart';

void main() {
  runApp(TaskApp(service: TaskService(InMemoryTaskRepository())));
}

class TaskApp extends StatelessWidget {
  const TaskApp({super.key, required this.service});

  final TaskService service;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daftar Tugas',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: TaskListPage(service: service),
    );
  }
}
