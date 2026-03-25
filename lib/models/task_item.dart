enum TaskStatus { todo, inProgress, done }

enum RecurrenceType { none, daily, weekly }

class TaskItem {
  TaskItem({
    this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.status,
    this.blockedByTaskId,
    this.recurrence = RecurrenceType.none,
  });

  final int? id;
  final String title;
  final String description;
  final DateTime dueDate;
  final TaskStatus status;
  final int? blockedByTaskId;
  final RecurrenceType recurrence;

  TaskItem copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? dueDate,
    TaskStatus? status,
    int? blockedByTaskId,
    bool clearBlockedBy = false,
    RecurrenceType? recurrence,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      blockedByTaskId: clearBlockedBy
          ? null
          : (blockedByTaskId ?? this.blockedByTaskId),
      recurrence: recurrence ?? this.recurrence,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'description': description,
      'due_date': dueDate.toIso8601String(),
      'status': status.name,
      'blocked_by_task_id': blockedByTaskId,
      'recurrence': recurrence.name,
    };
  }

  factory TaskItem.fromMap(Map<String, Object?> map) {
    return TaskItem(
      id: map['id'] as int?,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      dueDate:
          DateTime.tryParse(map['due_date'] as String? ?? '') ?? DateTime.now(),
      status: TaskStatus.values.firstWhere(
        (value) => value.name == map['status'],
        orElse: () => TaskStatus.todo,
      ),
      blockedByTaskId: map['blocked_by_task_id'] as int?,
      recurrence: RecurrenceType.values.firstWhere(
        (value) => value.name == map['recurrence'],
        orElse: () => RecurrenceType.none,
      ),
    );
  }
}
