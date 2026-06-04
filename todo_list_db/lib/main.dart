import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = TaskStore();
  await store.load();
  runApp(TaskApp(store: store));
}

class TaskApp extends StatelessWidget {
  const TaskApp({super.key, required this.store});

  final TaskStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lista de Tarefas',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: TaskHomePage(store: store),
    );
  }
}

class TaskHomePage extends StatefulWidget {
  const TaskHomePage({super.key, required this.store});

  final TaskStore store;

  @override
  State<TaskHomePage> createState() => _TaskHomePageState();
}

class _TaskHomePageState extends State<TaskHomePage> {
  final TextEditingController _taskController = TextEditingController();
  final TextEditingController _idController = TextEditingController();

  List<TaskItem> _tasks = [];
  TaskItem? _editingTask;
  TaskItem? _taskById;
  bool _done = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  @override
  void dispose() {
    _taskController.dispose();
    _idController.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    await widget.store.load();
    if (!mounted) return;
    setState(() {
      _tasks = widget.store.tasks;
      _loading = false;
    });
  }

  void _clearForm() {
    setState(() {
      _editingTask = null;
      _done = false;
      _taskController.clear();
    });
  }

  Future<void> _saveTask() async {
    final taskText = _taskController.text.trim();
    if (taskText.isEmpty) {
      _showMessage('Digite o nome da tarefa.');
      return;
    }

    if (_editingTask == null) {
      await widget.store.addTask(taskText, _done);
      _showMessage('Tarefa criada.');
    } else {
      await widget.store.updateTask(
        _editingTask!.id,
        taskText,
        _done,
      );
      _showMessage('Tarefa atualizada.');
    }

    if (!mounted) return;
    setState(() {
      _tasks = widget.store.tasks;
      _taskById = null;
    });
    _clearForm();
  }

  void _searchById() {
    final id = int.tryParse(_idController.text.trim());
    if (id == null) {
      _showMessage('Informe um ID válido.');
      return;
    }

    setState(() {
      _taskById = widget.store.findById(id);
    });

    if (_taskById == null) {
      _showMessage('Nenhuma tarefa encontrada para o ID $id.');
    }
  }

  void _startEdit(TaskItem task) {
    setState(() {
      _editingTask = task;
      _taskController.text = task.title;
      _done = task.done;
    });
  }

  Future<void> _toggleDone(TaskItem task) async {
    await widget.store.updateTask(task.id, task.title, !task.done);
    if (!mounted) return;
    setState(() {
      _tasks = widget.store.tasks;
      if (_taskById?.id == task.id) {
        _taskById = widget.store.findById(task.id);
      }
    });
  }

  Future<void> _deleteTask(TaskItem task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir tarefa'),
        content: Text('Deseja excluir "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await widget.store.deleteTask(task.id);
    if (!mounted) return;

    setState(() {
      _tasks = widget.store.tasks;
      if (_editingTask?.id == task.id) {
        _editingTask = null;
        _taskController.clear();
        _done = false;
      }
      if (_taskById?.id == task.id) {
        _taskById = null;
      }
    });

    _showMessage('Tarefa excluída.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de Tarefas'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _InfoCard(
                            label: 'Total',
                            value: _tasks.length.toString(),
                            icon: Icons.list_alt,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _InfoCard(
                            label: 'Concluídas',
                            value: _tasks.where((task) => task.done).length.toString(),
                            icon: Icons.check_circle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _editingTask == null ? 'Nova tarefa' : 'Editar tarefa #${_editingTask!.id}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _taskController,
                              decoration: const InputDecoration(
                                labelText: 'Descrição da tarefa',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              value: _done,
                              onChanged: (value) {
                                setState(() {
                                  _done = value;
                                });
                              },
                              title: const Text('Tarefa concluída'),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: _saveTask,
                                    icon: Icon(_editingTask == null ? Icons.add : Icons.save),
                                    label: Text(_editingTask == null ? 'Criar' : 'Atualizar'),
                                  ),
                                ),
                                if (_editingTask != null) ...[
                                  const SizedBox(width: 12),
                                  OutlinedButton(
                                    onPressed: _clearForm,
                                    child: const Text('Cancelar'),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _idController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Buscar tarefa por ID',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.tonalIcon(
                                    onPressed: _searchById,
                                    icon: const Icon(Icons.search),
                                    label: const Text('Buscar'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                OutlinedButton(
                                  onPressed: () {
                                    setState(() {
                                      _taskById = null;
                                      _idController.clear();
                                    });
                                  },
                                  child: const Text('Limpar'),
                                ),
                              ],
                            ),
                            if (_taskById != null) ...[
                              const SizedBox(height: 12),
                              _TaskCard(
                                task: _taskById!,
                                onEdit: _startEdit,
                                onDelete: _deleteTask,
                                onToggleDone: _toggleDone,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Todas as tarefas',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    _tasks.isEmpty
                        ? const Center(child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('Nenhuma tarefa cadastrada.'),
                          ))
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _tasks.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final task = _tasks[index];
                              return _TaskCard(
                                task: task,
                                onEdit: _startEdit,
                                onDelete: _deleteTask,
                                onToggleDone: _toggleDone,
                              );
                            },
                          ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleDone,
  });

  final TaskItem task;
  final void Function(TaskItem task) onEdit;
  final Future<void> Function(TaskItem task) onDelete;
  final Future<void> Function(TaskItem task) onToggleDone;

  @override
  Widget build(BuildContext context) {
    final style = task.done ? const TextStyle(decoration: TextDecoration.lineThrough) : null;

    return Card(
      child: ListTile(
        leading: Checkbox(
          value: task.done,
          onChanged: (_) => onToggleDone(task),
        ),
        title: Text(task.title, style: style),
        subtitle: Text('ID: ${task.id} | Criada em: ${_formatDate(task.createdAt)}'),
        trailing: Wrap(
          spacing: 4,
          children: [
            IconButton(
              tooltip: 'Editar',
              onPressed: () => onEdit(task),
              icon: const Icon(Icons.edit),
            ),
            IconButton(
              tooltip: 'Excluir',
              onPressed: () => onDelete(task),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 30),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.done,
    required this.createdAt,
  });

  final int id;
  final String title;
  final bool done;
  final DateTime createdAt;

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'title': title,
      'done': done,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    return TaskItem(
      id: json['id'] as int,
      title: json['title'] as String,
      done: json['done'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class TaskStore {
  static const _storageKey = 'todo_list_db_tasks';

  final List<TaskItem> _tasks = [];

  List<TaskItem> get tasks => List.unmodifiable(_tasks);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    _tasks.clear();
    if (raw == null || raw.isEmpty) {
      return;
    }

    final decoded = jsonDecode(raw) as List<dynamic>;
    _tasks.addAll(
      decoded.map((item) => TaskItem.fromJson(item as Map<String, dynamic>)),
    );
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_tasks.map((task) => task.toJson()).toList());
    await prefs.setString(_storageKey, raw);
  }

  Future<void> addTask(String title, bool done) async {
    final nextId = _tasks.isEmpty ? 1 : _tasks.map((task) => task.id).reduce((a, b) => a > b ? a : b) + 1;
    _tasks.insert(
      0,
      TaskItem(
        id: nextId,
        title: title,
        done: done,
        createdAt: DateTime.now(),
      ),
    );
    await _save();
  }

  Future<void> updateTask(int id, String title, bool done) async {
    final index = _tasks.indexWhere((task) => task.id == id);
    if (index == -1) {
      return;
    }

    _tasks[index] = TaskItem(
      id: id,
      title: title,
      done: done,
      createdAt: _tasks[index].createdAt,
    );
    await _save();
  }

  Future<void> deleteTask(int id) async {
    _tasks.removeWhere((task) => task.id == id);
    await _save();
  }

  TaskItem? findById(int id) {
    for (final task in _tasks) {
      if (task.id == id) {
        return task;
      }
    }
    return null;
  }
}
