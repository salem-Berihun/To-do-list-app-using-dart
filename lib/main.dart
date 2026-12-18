import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

void main() {
  runApp(const ProviderScope(child: TodoApp()));
}

class Todo {
  const Todo({
    required this.id,
    required this.title,
    this.note,
    this.dueDate,
    this.isDone = false,
  });

  final String id;
  final String title;
  final String? note;
  final DateTime? dueDate;
  final bool isDone;

  Todo copyWith({
    String? title,
    String? note,
    bool clearNote = false,
    DateTime? dueDate,
    bool clearDueDate = false,
    bool? isDone,
  }) {
    return Todo(
      id: id,
      title: title ?? this.title,
      note: clearNote ? null : (note ?? this.note),
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      isDone: isDone ?? this.isDone,
    );
  }
}

String _formatDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

// App-wide Theme Mode (Light / Dark)
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;

  void toggle() {
    state = state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

// App-wide Todo List State
class TodoNotifier extends Notifier<List<Todo>> {
  @override
  List<Todo> build() => [
        Todo(
          id: '1',
          title: 'Review Chapter 3B slides',
          note: 'Focus on Riverpod and go_router',
          dueDate: DateTime.now().add(const Duration(days: 1)),
        ),
        const Todo(
          id: '2',
          title: 'Record 1-minute Loom demo',
        ),
      ];

  void addTodo({
    required String title,
    String? note,
    DateTime? dueDate,
  }) {
    final trimmedNote = note?.trim();
    final newTodo = Todo(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title.trim(),
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      dueDate: dueDate,
    );
    state = [...state, newTodo];
  }

  void toggleDone(String id) {
    state = [
      for (final todo in state)
        if (todo.id == id) todo.copyWith(isDone: !todo.isDone) else todo,
    ];
  }

  void editTodo({
    required String id,
    required String title,
    String? note,
    DateTime? dueDate,
  }) {
    final trimmedNote = note?.trim();
    state = [
      for (final todo in state)
        if (todo.id == id)
          todo.copyWith(
            title: title.trim(),
            note: trimmedNote,
            clearNote: trimmedNote == null || trimmedNote.isEmpty,
            dueDate: dueDate,
            clearDueDate: dueDate == null,
          )
        else
          todo,
    ];
  }

  int deleteTodo(String id) {
    final index = state.indexWhere((t) => t.id == id);
    if (index != -1) {
      state = [
        for (final todo in state)
          if (todo.id != id) todo,
      ];
    }
    return index;
  }

  void restoreTodo(int index, Todo todo) {
    final updated = [...state];
    final safeIndex = index.clamp(0, updated.length);
    updated.insert(safeIndex, todo);
    state = updated;
  }
}

final todoProvider =
    NotifierProvider<TodoNotifier, List<Todo>>(TodoNotifier.new);

final _router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const TodoListScreen(),
    ),
    // Declare /todo/new BEFORE /todo/:id so "new" isn't treated as an :id
    GoRoute(
      path: '/todo/new',
      builder: (context, state) => const TodoDetailScreen(),
    ),
    GoRoute(
      path: '/todo/:id',
      builder: (context, state) {
        final id = state.pathParameters['id'];
        return TodoDetailScreen(todoId: id);
      },
    ),
  ],
);

class TodoApp extends ConsumerWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    const seed = Color(0xFF2E7D32);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Todo App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: themeMode,
      routerConfig: _router,
    );
  }
}

class TodoListScreen extends ConsumerWidget {
  const TodoListScreen({super.key});

void _handleDelete(BuildContext context, WidgetRef ref, Todo todo) {
    final notifier = ref.read(todoProvider.notifier);
    final removedIndex = notifier.deleteTodo(todo.id);

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted "${todo.title}"'),
        duration: const Duration(seconds: 4),
        persist: false, // <-- Forces auto-dismiss even with an UNDO action
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            notifier.restoreTodo(removedIndex, todo);
            messenger.hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todos = ref.watch(todoProvider);
    final themeMode = ref.watch(themeModeProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: [
          IconButton(
            tooltip: 'Switch Theme',
            icon: Icon(
              themeMode == ThemeMode.light
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
            ),
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
        ],
      ),
      body: todos.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No todos yet.'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => context.push('/todo/new'),
                    icon: const Icon(Icons.add),
                    label: const Text('Add your first todo'),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: todos.length,
              itemBuilder: (context, index) {
                final todo = todos[index];

                return Dismissible(
                  key: ValueKey(todo.id),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => _handleDelete(context, ref, todo),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: cs.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.delete, color: cs.onErrorContainer),
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: todo.isDone
                          ? cs.surfaceContainerHighest
                          : cs.primaryContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      onTap: () => context.push('/todo/${todo.id}'),
                      leading: Checkbox(
                        value: todo.isDone,
                        onChanged: (_) =>
                            ref.read(todoProvider.notifier).toggleDone(todo.id),
                      ),
                      title: Text(
                        todo.title,
                        style: TextStyle(
                          decoration: todo.isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                      subtitle: todo.dueDate != null
                          ? Text('Due: ${_formatDate(todo.dueDate!)}')
                          : null,
                      trailing: IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _handleDelete(context, ref, todo),
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add Todo',
        onPressed: () => context.push('/todo/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class TodoDetailScreen extends ConsumerStatefulWidget {
  const TodoDetailScreen({super.key, this.todoId});

  final String? todoId;

  @override
  ConsumerState<TodoDetailScreen> createState() => _TodoDetailScreenState();
}

class _TodoDetailScreenState extends ConsumerState<TodoDetailScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  DateTime? _dueDate;
  bool _notFound = false;

  bool get _isEditing => widget.todoId != null;

  @override
  void initState() {
    super.initState();
    String initialTitle = '';
    String initialNote = '';

    if (_isEditing) {
      final todos = ref.read(todoProvider);
      final existing = todos.where((t) => t.id == widget.todoId).firstOrNull;
      if (existing == null) {
        _notFound = true;
      } else {
        initialTitle = existing.title;
        initialNote = existing.note ?? '';
        _dueDate = existing.dueDate;
      }
    }

    _titleController = TextEditingController(text: initialTitle);
    _noteController = TextEditingController(text: initialNote);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final notifier = ref.read(todoProvider.notifier);
    if (_isEditing) {
      notifier.editTodo(
        id: widget.todoId!,
        title: title,
        note: _noteController.text,
        dueDate: _dueDate,
      );
    } else {
      notifier.addTodo(
        title: title,
        note: _noteController.text,
        dueDate: _dueDate,
      );
    }

    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _delete() {
    if (!_isEditing) return;
    ref.read(todoProvider.notifier).deleteTodo(widget.todoId!);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_notFound) {
      return Scaffold(
        appBar: AppBar(title: const Text('Todo Detail')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Todo not found',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  "The task you're looking for doesn't exist.",
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Back to Todos'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Todo' : 'New Todo'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleController,
              autofocus: !_isEditing,
              decoration: const InputDecoration(
                labelText: 'Title *',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDueDate,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(
                      _dueDate == null
                          ? 'Set due date (optional)'
                          : 'Due: ${_formatDate(_dueDate!)}',
                    ),
                  ),
                ),
                if (_dueDate != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Clear due date',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _dueDate = null),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _titleController,
              builder: (context, value, _) {
                final isValid = value.text.trim().isNotEmpty;
                return FilledButton(
                  onPressed: isValid ? _save : null,
                  child: const Text('Save'),
                );
              },
            ),
            if (_isEditing) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}