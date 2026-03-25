import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/task_item.dart';

class TaskRepository {
  static const _dbName = 'tasks.db';
  static const _tableName = 'tasks';

  Database? _database;

  Future<Database> _db() async {
    if (_database != null) {
      return _database!;
    }

    final dbPath = await getDatabasesPath();
    _database = await openDatabase(
      join(dbPath, _dbName),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            description TEXT NOT NULL,
            due_date TEXT NOT NULL,
            status TEXT NOT NULL,
            blocked_by_task_id INTEGER,
            recurrence TEXT NOT NULL
          )
        ''');
      },
    );

    return _database!;
  }

  Future<List<TaskItem>> getTasks() async {
    final db = await _db();
    final rows = await db.query(_tableName, orderBy: 'due_date ASC');
    return rows.map(TaskItem.fromMap).toList();
  }

  Future<void> createTask(TaskItem task) async {
    await Future<void>.delayed(const Duration(seconds: 2));
    final db = await _db();
    await db.insert(_tableName, task.toMap()..remove('id'));
  }

  Future<void> updateTask(TaskItem task, {TaskItem? previousTask}) async {
    await Future<void>.delayed(const Duration(seconds: 2));
    final db = await _db();

    await db.update(
      _tableName,
      task.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: <Object?>[task.id],
    );

    final justCompleted =
        previousTask != null &&
        previousTask.status != TaskStatus.done &&
        task.status == TaskStatus.done;

    if (justCompleted && task.recurrence != RecurrenceType.none) {
      final nextDate = switch (task.recurrence) {
        RecurrenceType.daily => task.dueDate.add(const Duration(days: 1)),
        RecurrenceType.weekly => task.dueDate.add(const Duration(days: 7)),
        RecurrenceType.none => task.dueDate,
      };

      final duplicate = task.copyWith(
        id: null,
        dueDate: nextDate,
        status: TaskStatus.todo,
      );

      await db.insert(_tableName, duplicate.toMap()..remove('id'));
    }
  }

  Future<void> deleteTask(int id) async {
    final db = await _db();
    await db.delete(_tableName, where: 'id = ?', whereArgs: <Object?>[id]);

    await db.update(
      _tableName,
      <String, Object?>{'blocked_by_task_id': null},
      where: 'blocked_by_task_id = ?',
      whereArgs: <Object?>[id],
    );
  }
}

class TaskDraftStore {
  static const _titleKey = 'task_draft_title';
  static const _descriptionKey = 'task_draft_description';
  static const _dueDateKey = 'task_draft_due_date';
  static const _statusKey = 'task_draft_status';
  static const _blockedByKey = 'task_draft_blocked_by';
  static const _recurrenceKey = 'task_draft_recurrence';

  Future<TaskDraft> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final dateText = prefs.getString(_dueDateKey);
    return TaskDraft(
      title: prefs.getString(_titleKey) ?? '',
      description: prefs.getString(_descriptionKey) ?? '',
      dueDate: dateText == null ? null : DateTime.tryParse(dateText),
      status: TaskStatus.values.firstWhere(
        (value) => value.name == prefs.getString(_statusKey),
        orElse: () => TaskStatus.todo,
      ),
      blockedByTaskId: prefs.getInt(_blockedByKey),
      recurrence: RecurrenceType.values.firstWhere(
        (value) => value.name == prefs.getString(_recurrenceKey),
        orElse: () => RecurrenceType.none,
      ),
    );
  }

  Future<void> saveDraft(TaskDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_titleKey, draft.title);
    await prefs.setString(_descriptionKey, draft.description);
    if (draft.dueDate != null) {
      await prefs.setString(_dueDateKey, draft.dueDate!.toIso8601String());
    } else {
      await prefs.remove(_dueDateKey);
    }

    await prefs.setString(_statusKey, draft.status.name);
    if (draft.blockedByTaskId == null) {
      await prefs.remove(_blockedByKey);
    } else {
      await prefs.setInt(_blockedByKey, draft.blockedByTaskId!);
    }
    await prefs.setString(_recurrenceKey, draft.recurrence.name);
  }

  Future<void> clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_titleKey);
    await prefs.remove(_descriptionKey);
    await prefs.remove(_dueDateKey);
    await prefs.remove(_statusKey);
    await prefs.remove(_blockedByKey);
    await prefs.remove(_recurrenceKey);
  }
}

class TaskDraft {
  const TaskDraft({
    required this.title,
    required this.description,
    required this.status,
    required this.recurrence,
    this.dueDate,
    this.blockedByTaskId,
  });

  final String title;
  final String description;
  final DateTime? dueDate;
  final TaskStatus status;
  final int? blockedByTaskId;
  final RecurrenceType recurrence;
}
