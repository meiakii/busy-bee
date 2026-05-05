import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category.dart';
import '../models/task.dart';
import 'alarm_service.dart';

class TaskService {
  TaskService(this._uid);
  final String _uid;

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .collection('tasks');

  Stream<List<Task>> watchTasks() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Task.fromDoc).toList());
  }

  Future<void> addTask(
    String title, {
    String? description,
    Category? category,
    DateTime? alarmAt,
  }) async {
    final data = <String, dynamic>{
      'title': title,
      'description': description,
      'done': false,
      'createdAt': FieldValue.serverTimestamp(),
      if (category != null) ...{
        'categoryId': category.id,
        'categoryName': category.name,
        'categoryColor': category.color,
        'categoryIcon': category.icon,
      },
      if (alarmAt != null) 'alarmAt': Timestamp.fromDate(alarmAt),
    };
    final docRef = await _col.add(data);

    if (alarmAt != null) {
      final alarmId = AlarmService.instance.alarmIdFor(docRef.id);
      await docRef.update({'alarmId': alarmId});
      final task = Task(
        id: docRef.id,
        title: title,
        description: description,
        done: false,
        createdAt: DateTime.now(),
        categoryId: category?.id,
        categoryName: category?.name,
        categoryColor: category?.color,
        categoryIcon: category?.icon,
        alarmAt: alarmAt,
        alarmId: alarmId,
      );
      await AlarmService.instance.schedule(task);
    }
  }

  Future<void> updateTask(
    Task task, {
    required String title,
    String? description,
    Category? category,
    DateTime? alarmAt,
  }) async {
    final newAlarmId = alarmAt != null
        ? AlarmService.instance.alarmIdFor(task.id)
        : null;

    await _col.doc(task.id).update({
      'title': title,
      'description': description,
      'categoryId': category?.id,
      'categoryName': category?.name,
      'categoryColor': category?.color,
      'categoryIcon': category?.icon,
      'alarmAt': alarmAt != null ? Timestamp.fromDate(alarmAt) : null,
      'alarmId': newAlarmId,
    });

    // Alarm reconciliation: cancel old (no-op if none), schedule new (if any).
    if (task.alarmId != null) {
      await AlarmService.instance.cancel(task.alarmId!);
    }
    if (alarmAt != null) {
      final updated = Task(
        id: task.id,
        title: title,
        description: description,
        done: task.done,
        createdAt: task.createdAt,
        categoryId: category?.id,
        categoryName: category?.name,
        categoryColor: category?.color,
        categoryIcon: category?.icon,
        alarmAt: alarmAt,
        alarmId: newAlarmId,
      );
      await AlarmService.instance.schedule(updated);
    }
  }

  Future<void> toggleDone(Task task) async {
    final markingDone = !task.done;
    await _col.doc(task.id).update({
      'done': markingDone,
      'completedAt': markingDone
          ? FieldValue.serverTimestamp()
          : FieldValue.delete(),
    });
    if (markingDone && task.alarmId != null) {
      await AlarmService.instance.cancel(task.alarmId!);
    }
  }

  Future<void> deleteTask(String id) async {
    final snap = await _col.doc(id).get();
    final alarmId = (snap.data()?['alarmId'] as num?)?.toInt();
    await _col.doc(id).delete();
    if (alarmId != null) {
      await AlarmService.instance.cancel(alarmId);
    }
  }

  /// Snooze an existing alarm by [duration] from now.
  Future<void> snoozeAlarm(Task task, {Duration duration = const Duration(minutes: 10)}) async {
    final newAlarmAt = DateTime.now().add(duration);
    await updateTask(
      task,
      title: task.title,
      category: task.categoryId == null
          ? null
          : Category(
              id: task.categoryId!,
              name: task.categoryName ?? '',
              color: task.categoryColor ?? '#A8D5E5',
              icon: task.categoryIcon ?? '📌',
              order: 0,
              isDefault: false,
            ),
      alarmAt: newAlarmAt,
    );
  }
}

final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

final taskServiceProvider = Provider<TaskService?>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return null;
  return TaskService(user.uid);
});

final tasksProvider = StreamProvider<List<Task>>((ref) {
  final service = ref.watch(taskServiceProvider);
  if (service == null) return Stream.value(const <Task>[]);
  return service.watchTasks();
});

/// Single task by ID — used by AlarmRingScreen which knows only the ID.
final taskByIdProvider =
    Provider.family<Task?, String>((ref, taskId) {
  final tasks = ref.watch(tasksProvider).asData?.value ?? const <Task>[];
  for (final t in tasks) {
    if (t.id == taskId) return t;
  }
  return null;
});
