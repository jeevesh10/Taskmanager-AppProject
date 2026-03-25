import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:async';

import '../data/task_repository.dart';
import '../models/task_item.dart';

class TaskFormSheet extends StatefulWidget {
  const TaskFormSheet({
    required this.allTasks,
    required this.onSubmit,
    this.initialTask,
    super.key,
  });

  final TaskItem? initialTask;
  final List<TaskItem> allTasks;
  final Future<void> Function(TaskItem task) onSubmit;

  @override
  State<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<TaskFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _draftStore = TaskDraftStore();
  Timer? _draftDebounce;

  late DateTime _dueDate;
  TaskStatus _status = TaskStatus.todo;
  int? _blockedByTaskId;
  RecurrenceType _recurrence = RecurrenceType.none;
  bool _isSaving = false;
  bool _isLoadingDraft = false;

  bool get _isEditing => widget.initialTask != null;
  DateFormat get _dateFormat => DateFormat.yMMMEd();

  List<TaskItem> get _blockedByCandidates {
    return widget.allTasks
        .where((task) => !_isEditing || task.id != widget.initialTask!.id)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    final task = widget.initialTask;
    if (task != null) {
      _titleController.text = task.title;
      _descriptionController.text = task.description;
      _dueDate = task.dueDate;
      _status = task.status;
      _blockedByTaskId = task.blockedByTaskId;
      _recurrence = task.recurrence;
    } else {
      _dueDate = DateTime.now().add(const Duration(days: 1));
      _loadDraftForCreate();
    }

    _titleController.addListener(_scheduleDraftSave);
    _descriptionController.addListener(_scheduleDraftSave);
  }

  Future<void> _loadDraftForCreate() async {
    setState(() => _isLoadingDraft = true);
    final draft = await _draftStore.loadDraft();
    if (!mounted) {
      return;
    }

    setState(() {
      _titleController.text = draft.title;
      _descriptionController.text = draft.description;
      _dueDate = draft.dueDate ?? _dueDate;
      _status = draft.status;
      _blockedByTaskId = draft.blockedByTaskId;
      _recurrence = draft.recurrence;
      _isLoadingDraft = false;
    });
  }

  void _scheduleDraftSave() {
    if (_isEditing || _isLoadingDraft) return;
    _draftDebounce?.cancel();
    _draftDebounce = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      await _draftStore.saveDraft(
        TaskDraft(
          title: _titleController.text,
          description: _descriptionController.text,
          dueDate: _dueDate,
          status: _status,
          blockedByTaskId: _blockedByTaskId,
          recurrence: _recurrence,
        ),
      );
    });
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null) {
      return;
    }

    setState(() => _dueDate = selected);
    _scheduleDraftSave();
  }

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid || _isSaving) {
      return;
    }

    setState(() => _isSaving = true);

    final task = TaskItem(
      id: widget.initialTask?.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      dueDate: _dueDate,
      status: _status,
      blockedByTaskId: _blockedByTaskId,
      recurrence: _recurrence,
    );

    await widget.onSubmit(task);

    if (!_isEditing) {
      await _draftStore.clearDraft();
    }

    if (!mounted) {
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _draftDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _isEditing ? 'Edit Task' : 'Create Task',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  enabled: !_isSaving,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Title is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !_isSaving,
                  minLines: 3,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Description'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Description is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _isSaving ? null : _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Due Date'),
                    child: Text(_dateFormat.format(_dueDate)),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<TaskStatus>(
                  initialValue: _status,
                  onChanged: _isSaving
                      ? null
                      : (value) async {
                          if (value == null) {
                            return;
                          }
                          setState(() => _status = value);
                          _scheduleDraftSave();
                        },
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: TaskStatus.values
                      .map(
                        (status) => DropdownMenuItem<TaskStatus>(
                          value: status,
                          child: Text(_statusLabel(status)),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: _blockedByTaskId,
                  onChanged: _isSaving
                      ? null
                      : (value) async {
                          setState(() => _blockedByTaskId = value);
                          _scheduleDraftSave();
                        },
                  decoration: const InputDecoration(
                    labelText: 'Blocked By (optional)',
                  ),
                  items: <DropdownMenuItem<int?>>[
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('None'),
                    ),
                    ..._blockedByCandidates.map(
                      (task) => DropdownMenuItem<int?>(
                        value: task.id,
                        child: Text(task.title),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<RecurrenceType>(
                  initialValue: _recurrence,
                  onChanged: _isSaving
                      ? null
                      : (value) async {
                          if (value == null) {
                            return;
                          }
                          setState(() => _recurrence = value);
                          _scheduleDraftSave();
                        },
                  decoration: const InputDecoration(labelText: 'Recurring'),
                  items: RecurrenceType.values
                      .map(
                        (recurrence) => DropdownMenuItem<RecurrenceType>(
                          value: recurrence,
                          child: Text(_recurrenceLabel(recurrence)),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _submit,
                    icon: _isSaving
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(_isSaving ? 'Saving...' : 'Save'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _statusLabel(TaskStatus status) {
    return switch (status) {
      TaskStatus.todo => 'To-Do',
      TaskStatus.inProgress => 'In Progress',
      TaskStatus.done => 'Done',
    };
  }

  String _recurrenceLabel(RecurrenceType recurrence) {
    return switch (recurrence) {
      RecurrenceType.none => 'None',
      RecurrenceType.daily => 'Daily',
      RecurrenceType.weekly => 'Weekly',
    };
  }
}
