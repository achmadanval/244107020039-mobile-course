import 'package:flutter/material.dart';

import 'in_memory_task_repository.dart';
import 'task_list_page.dart';
import 'task_service.dart';
import 'telemetry/beta_telemetry_page.dart';
import 'telemetry/telemetry_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final telemetry = await TelemetryBootstrap.initialize();
  runApp(
    TaskApp(
      service: TaskService(InMemoryTaskRepository()),
      telemetry: telemetry,
    ),
  );
}

class TaskApp extends StatelessWidget {
  const TaskApp({super.key, required this.service, required this.telemetry});

  final TaskService service;
  final TelemetryService telemetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daftar Tugas',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: Builder(
        builder: (context) => TaskListPage(
          service: service,
          actions: [
            IconButton(
              key: const Key('open-telemetry-button'),
              tooltip: 'Telemetry & beta',
              icon: const Icon(Icons.monitor_heart_outlined),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BetaTelemetryPage(telemetry: telemetry),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
