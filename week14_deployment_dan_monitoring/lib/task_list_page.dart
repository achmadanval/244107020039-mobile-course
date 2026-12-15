import 'package:flutter/material.dart';

import 'is_valid_task_title.dart';
import 'task_service.dart';

class TaskListPage extends StatefulWidget {
  const TaskListPage({
    super.key,
    required this.service,
    this.actions = const <Widget>[],
  });

  final TaskService service;
  final List<Widget> actions;

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  final TextEditingController _titleController = TextEditingController();
  final List<String> _tasks = <String>[];

  bool _isLoading = true;
  String? _loadError;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    if (!_isLoading) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      final tasks = await widget.service.loadTasks();
      if (!mounted) {
        return;
      }
      setState(() {
        _tasks
          ..clear()
          ..addAll(tasks);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadError = 'Gagal memuat tugas: $error';
        _isLoading = false;
      });
    }
  }

  void _saveTask() {
    final rawTitle = _titleController.text;
    if (!isValidTaskTitle(rawTitle)) {
      setState(() {
        _validationError = 'Judul tugas tidak boleh kosong';
      });
      return;
    }

    setState(() {
      _tasks.add(rawTitle.trim());
      _validationError = null;
      _titleController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar tugas'),
        actions: widget.actions,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('task-title-field'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Judul tugas',
                  border: OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _saveTask(),
              ),
              if (_validationError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _validationError!,
                  key: const Key('task-title-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 12),
              ElevatedButton(
                key: const Key('save-task-button'),
                onPressed: _saveTask,
                child: const Text('Simpan'),
              ),
              const SizedBox(height: 16),
              Expanded(child: _buildContent()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('task-loading-indicator')),
      );
    }

    if (_loadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _loadError!,
              key: const Key('task-error-message'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: _loadTasks, child: const Text('Coba lagi')),
          ],
        ),
      );
    }

    if (_tasks.isEmpty) {
      return const Center(
        child: Text('Belum ada tugas', key: Key('task-empty-state')),
      );
    }

    return ListView.separated(
      itemCount: _tasks.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        return ListTile(
          leading: const Icon(Icons.task_alt),
          title: Text(_tasks[index]),
        );
      },
    );
  }
}
