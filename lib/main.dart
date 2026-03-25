import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/task_repository.dart';
import 'models/task_item.dart';
import 'theme/app_themes.dart';
import 'widgets/task_form_sheet.dart';

void main() {
  runApp(const TaskApp());
}

class TaskApp extends StatefulWidget {
  const TaskApp({super.key});

  @override
  State<TaskApp> createState() => _TaskAppState();
}

class _TaskAppState extends State<TaskApp> {
  static const _seedIndexKey = 'theme_seed_index';
  static const _themeModeKey = 'theme_mode_index'; // 0 system, 1 light, 2 dark

  ThemeMode _themeMode = ThemeMode.system;
  int _seedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadThemePrefs();
  }

  Future<void> _loadThemePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final seed = prefs.getInt(_seedIndexKey) ?? 0;
    final modeIndex = prefs.getInt(_themeModeKey) ?? 0;

    setState(() {
      _seedIndex = seed;
      _themeMode = switch (modeIndex) {
        1 => ThemeMode.light,
        2 => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    });
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _themeModeKey,
      mode == ThemeMode.light
          ? 1
          : mode == ThemeMode.dark
          ? 2
          : 0,
    );
    setState(() => _themeMode = mode);
  }

  Future<void> _setSeedIndex(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_seedIndexKey, index);
    setState(() => _seedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task Management',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: AppThemes.light(_seedIndex),
      darkTheme: AppThemes.dark(_seedIndex),
      home: TaskHomePage(
        seedIndex: _seedIndex,
        themeMode: _themeMode,
        onSetThemeMode: _setThemeMode,
        onSetSeedIndex: _setSeedIndex,
      ),
    );
  }
}

enum SortOption { dueAsc, dueDesc, status, titleAsc }

class TaskHomePage extends StatefulWidget {
  const TaskHomePage({
    super.key,
    required this.seedIndex,
    required this.themeMode,
    required this.onSetThemeMode,
    required this.onSetSeedIndex,
  });

  final int seedIndex;
  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode mode) onSetThemeMode;
  final Future<void> Function(int index) onSetSeedIndex;

  @override
  State<TaskHomePage> createState() => _TaskHomePageState();
}

class _TaskHomePageState extends State<TaskHomePage> {
  final TaskRepository _repository = TaskRepository();
  final TextEditingController _searchController = TextEditingController();
  final DateFormat _dateFormat = DateFormat.yMMMd();

  List<TaskItem> _tasks = <TaskItem>[];
  bool _isLoading = true;
  bool _isMutating = false;
  String _searchQuery = '';
  TaskStatus? _statusFilter;
  SortOption _sortOption = SortOption.dueAsc;

  @override
  void initState() {
    super.initState();
    _loadTasks();
    _searchController.addListener(() {
      setState(
        () => _searchQuery = _searchController.text.trim().toLowerCase(),
      );
    });
  }

  Future<void> _loadTasks() async {
    setState(() => _isLoading = true);
    final tasks = await _repository.getTasks();
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _isLoading = false;
    });
  }

  Future<void> _openCreateForm() async {
    if (_isMutating) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return TaskFormSheet(
          allTasks: _tasks,
          onSubmit: (task) async {
            await _repository.createTask(task);
            await _loadTasks();
          },
        );
      },
    );
  }

  Future<void> _openEditForm(TaskItem task) async {
    if (_isMutating) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return TaskFormSheet(
          initialTask: task,
          allTasks: _tasks,
          onSubmit: (updatedTask) async {
            await _repository.updateTask(updatedTask, previousTask: task);
            await _loadTasks();
          },
        );
      },
    );
  }

  Future<void> _deleteTask(TaskItem task) async {
    if (_isMutating) return;
    final id = task.id;
    if (id == null) return;

    setState(() => _isMutating = true);
    await _repository.deleteTask(id);
    await _loadTasks();
    if (!mounted) return;
    setState(() => _isMutating = false);

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Deleted "${task.title}"')));
  }

  Future<void> _confirmDelete(TaskItem task) async {
    final id = task.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete task?'),
          content: Text('Delete "${task.title}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _deleteTask(task);
    }
  }

  Future<void> _updateTaskStatus(TaskItem task, TaskStatus status) async {
    if (_isMutating) return;
    setState(() => _isMutating = true);
    final updated = task.copyWith(status: status);
    await _repository.updateTask(updated, previousTask: task);
    await _loadTasks();
    if (!mounted) return;
    setState(() => _isMutating = false);
  }

  Future<void> _clearDoneTasks() async {
    if (_isMutating) return;
    final doneTasks = _tasks.where((t) => t.status == TaskStatus.done).toList();
    if (doneTasks.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Clear completed tasks?'),
          content: Text('This will delete ${doneTasks.length} done task(s).'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() => _isMutating = true);
    for (final t in doneTasks) {
      final id = t.id;
      if (id != null) {
        await _repository.deleteTask(id);
      }
    }
    await _loadTasks();
    if (!mounted) return;
    setState(() => _isMutating = false);
  }

  TaskItem? _taskById(int? id) {
    if (id == null) return null;
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  bool _isBlocked(TaskItem task) {
    final blocker = _taskById(task.blockedByTaskId);
    if (blocker == null) return false;
    return blocker.status != TaskStatus.done;
  }

  List<TaskItem> _visibleTasks() {
    final filtered = _tasks.where((task) {
      final matchesSearch = task.title.toLowerCase().contains(_searchQuery);
      final matchesStatus =
          _statusFilter == null || task.status == _statusFilter;
      return matchesSearch && matchesStatus;
    }).toList();

    filtered.sort((a, b) {
      switch (_sortOption) {
        case SortOption.dueAsc:
          return a.dueDate.compareTo(b.dueDate);
        case SortOption.dueDesc:
          return b.dueDate.compareTo(a.dueDate);
        case SortOption.titleAsc:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case SortOption.status:
          return a.status.index.compareTo(b.status.index);
      }
    });

    return filtered;
  }

  Future<void> _openThemeSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) {
        final themeSeed = AppThemes
            .seeds[widget.seedIndex.clamp(0, AppThemes.seeds.length - 1)];

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(themeSeed.icon, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'Theme',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Appearance',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: const <ButtonSegment<ThemeMode>>[
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.system,
                      label: Text('System'),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      label: Text('Light'),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      label: Text('Dark'),
                    ),
                  ],
                  selected: <ThemeMode>{widget.themeMode},
                  onSelectionChanged: (selection) async {
                    final next = selection.first;
                    await widget.onSetThemeMode(next);
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  'Color Theme',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: List.generate(AppThemes.seeds.length, (i) {
                    final seed = AppThemes.seeds[i];
                    final selected = i == widget.seedIndex;
                    return ChoiceChip(
                      selected: selected,
                      avatar: Icon(
                        seed.icon,
                        size: 18,
                        color: selected
                            ? null
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      label: Text(seed.label),
                      onSelected: (_) async {
                        await widget.onSetSeedIndex(i);
                      },
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _statusLabel(TaskStatus status) {
    return switch (status) {
      TaskStatus.todo => 'To-Do',
      TaskStatus.inProgress => 'In Progress',
      TaskStatus.done => 'Done',
    };
  }

  @override
  Widget build(BuildContext context) {
    final visibleTasks = _visibleTasks();
    final allCounts = <TaskStatus, int>{
      for (final s in TaskStatus.values)
        s: _tasks.where((t) => t.status == s).length,
    };

    final bg = Theme.of(context).colorScheme.surfaceContainerHighest;
    final radius = BorderRadius.circular(18);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Manager'),
        actions: [
          IconButton(
            tooltip: 'Theme',
            icon: const Icon(Icons.palette_outlined),
            onPressed: _openThemeSheet,
          ),
        ],
      ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  bg.withOpacity(0.10),
                  bg.withOpacity(0.04),
                  Colors.transparent,
                ],
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: TextField(
                    controller: _searchController,
                    enabled: !_isMutating,
                    decoration: InputDecoration(
                      hintText: 'Search by title',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () => _searchController.clear(),
                              icon: const Icon(Icons.close),
                            )
                          : null,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 520;

                      final statusField = DropdownButtonFormField<TaskStatus?>(
                        initialValue: _statusFilter,
                        decoration: const InputDecoration(
                          labelText: 'Status filter',
                        ),
                        items: <DropdownMenuItem<TaskStatus?>>[
                          const DropdownMenuItem<TaskStatus?>(
                            value: null,
                            child: Text('All'),
                          ),
                          ...TaskStatus.values.map(
                            (status) => DropdownMenuItem<TaskStatus?>(
                              value: status,
                              child: Text(_statusLabel(status)),
                            ),
                          ),
                        ],
                        onChanged: _isMutating
                            ? null
                            : (value) => setState(() => _statusFilter = value),
                      );

                      final sortField = DropdownButtonFormField<SortOption>(
                        value: _sortOption,
                        decoration: const InputDecoration(labelText: 'Sort'),
                        items: SortOption.values
                            .map(
                              (s) => DropdownMenuItem<SortOption>(
                                value: s,
                                child: Text(_sortLabel(s)),
                              ),
                            )
                            .toList(),
                        onChanged: _isMutating
                            ? null
                            : (value) {
                                if (value == null) return;
                                setState(() => _sortOption = value);
                              },
                      );

                      final clearDone = allCounts[TaskStatus.done]! > 0
                          ? TextButton.icon(
                              onPressed: _clearDoneTasks,
                              icon: const Icon(Icons.delete_sweep_outlined),
                              label: const Text('Clear Done'),
                            )
                          : const SizedBox.shrink();

                      if (isNarrow) {
                        return Column(
                          children: [
                            statusField,
                            const SizedBox(height: 10),
                            sortField,
                            if (allCounts[TaskStatus.done]! > 0) ...[
                              const SizedBox(height: 10),
                              clearDone,
                            ],
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: statusField),
                          const SizedBox(width: 10),
                          Expanded(child: sortField),
                          if (allCounts[TaskStatus.done]! > 0) ...[
                            const SizedBox(width: 10),
                            Flexible(fit: FlexFit.loose, child: clearDone),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    children: <Widget>[
                      _CountChip(
                        label: 'To-Do',
                        value: allCounts[TaskStatus.todo] ?? 0,
                        icon: Icons.list_alt_outlined,
                      ),
                      _CountChip(
                        label: 'In Progress',
                        value: allCounts[TaskStatus.inProgress] ?? 0,
                        icon: Icons.timeline_outlined,
                      ),
                      _CountChip(
                        label: 'Done',
                        value: allCounts[TaskStatus.done] ?? 0,
                        icon: Icons.check_circle_outline,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : visibleTasks.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 44,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant
                                      .withOpacity(0.7),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No tasks found',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Try adjusting search or filters.',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          itemCount: visibleTasks.length,
                          separatorBuilder: (context, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final task = visibleTasks[index];
                            final blocker = _taskById(task.blockedByTaskId);
                            final isBlocked = _isBlocked(task);
                            final cardColor = isBlocked
                                ? Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest
                                : Theme.of(context).colorScheme.surface;

                            return Dismissible(
                              key: ValueKey(task.id),
                              direction: DismissDirection.endToStart,
                              confirmDismiss: (_) async => !_isMutating,
                              background: Container(
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                child: Icon(
                                  Icons.delete,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onErrorContainer,
                                ),
                              ),
                              onDismissed: (_) => _deleteTask(task),
                              child: Card(
                                color: cardColor,
                                elevation: isBlocked ? 0 : 1,
                                shape: RoundedRectangleBorder(
                                  borderRadius: radius,
                                ),
                                child: InkWell(
                                  borderRadius: radius,
                                  onTap: () => _openEditForm(task),
                                  child: Opacity(
                                    opacity: isBlocked ? 0.78 : 1,
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  task.title,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: isBlocked
                                                            ? Theme.of(context)
                                                                  .colorScheme
                                                                  .onSurfaceVariant
                                                            : null,
                                                      ),
                                                ),
                                              ),
                                              PopupMenuButton<TaskStatus>(
                                                tooltip: 'Change status',
                                                enabled: !_isMutating,
                                                onSelected: (status) =>
                                                    _updateTaskStatus(
                                                      task,
                                                      status,
                                                    ),
                                                itemBuilder: (context) {
                                                  return TaskStatus.values
                                                      .map(
                                                        (status) =>
                                                            PopupMenuItem<
                                                              TaskStatus
                                                            >(
                                                              value: status,
                                                              child: Text(
                                                                _statusLabel(
                                                                  status,
                                                                ),
                                                              ),
                                                            ),
                                                      )
                                                      .toList();
                                                },
                                                child: Chip(
                                                  label: Text(
                                                    _statusLabel(task.status),
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Delete task',
                                                icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 20,
                                                ),
                                                onPressed: _isMutating
                                                    ? null
                                                    : () =>
                                                          _confirmDelete(task),
                                              ),
                                            ],
                                          ),
                                          if (isBlocked) ...[
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.lock_rounded,
                                                  size: 16,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant
                                                      .withOpacity(0.9),
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  'Blocked',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelLarge
                                                      ?.copyWith(
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ],
                                          const SizedBox(height: 8),
                                          Text(
                                            task.description,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 6,
                                            children: [
                                              _MetaPill(
                                                icon: Icons.event_outlined,
                                                text: _dateFormat.format(
                                                  task.dueDate,
                                                ),
                                              ),
                                              if (blocker != null)
                                                _MetaPill(
                                                  icon:
                                                      Icons.lock_clock_outlined,
                                                  text: isBlocked
                                                      ? 'Blocked by: ${blocker.title}'
                                                      : 'Unblocked',
                                                ),
                                              if (task.recurrence !=
                                                  RecurrenceType.none)
                                                _MetaPill(
                                                  icon: Icons.repeat,
                                                  text:
                                                      task.recurrence ==
                                                          RecurrenceType.daily
                                                      ? 'Recurring: Daily'
                                                      : 'Recurring: Weekly',
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          if (_isMutating)
            Positioned.fill(
              child: AbsorbPointer(
                child: Container(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.06),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text('Updating...'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateForm,
        icon: const Icon(Icons.add),
        label: const Text('New Task'),
      ),
    );
  }
}

String _sortLabel(SortOption option) {
  return switch (option) {
    SortOption.dueAsc => 'Due soon',
    SortOption.dueDesc => 'Due later',
    SortOption.status => 'Status',
    SortOption.titleAsc => 'Title (A-Z)',
  };
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Text(text),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Chip(avatar: Icon(icon, size: 16), label: Text('$label: $value'));
  }
}
