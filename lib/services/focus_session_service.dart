import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'task_service.dart';

class FocusSessionService {
  FocusSessionService(this._uid);
  final String _uid;

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .collection('focus_sessions');

  Future<void> record({
    required String taskId,
    required String taskTitle,
    String? categoryId,
    String? categoryName,
    required DateTime startedAt,
    required DateTime endedAt,
    required Duration activeDuration,
    required String outcome,
  }) {
    return _col.add({
      'taskId': taskId,
      'taskTitle': taskTitle,
      'categoryId': ?categoryId,
      'categoryName': ?categoryName,
      'startedAt': Timestamp.fromDate(startedAt),
      'endedAt': Timestamp.fromDate(endedAt),
      'activeDurationMs': activeDuration.inMilliseconds,
      'outcome': outcome,
    });
  }
}

final focusSessionServiceProvider = Provider<FocusSessionService?>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return null;
  return FocusSessionService(user.uid);
});
