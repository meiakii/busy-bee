import 'package:cloud_firestore/cloud_firestore.dart';

class Task {
  const Task({
    required this.id,
    required this.title,
    required this.done,
    required this.createdAt,
    this.description,
    this.completedAt,
    this.categoryId,
    this.categoryName,
    this.categoryColor,
    this.categoryIcon,
    this.alarmAt,
    this.alarmId,
  });

  final String id;
  final String title;
  final String? description;
  final bool done;
  final DateTime createdAt;
  final DateTime? completedAt;
  final String? categoryId;
  final String? categoryName;
  final String? categoryColor;
  final String? categoryIcon;
  final DateTime? alarmAt;
  final int? alarmId;

  factory Task.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Task(
      id: doc.id,
      title: (data['title'] as String?) ?? '',
      description: data['description'] as String?,
      done: (data['done'] as bool?) ?? false,
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      categoryId: data['categoryId'] as String?,
      categoryName: data['categoryName'] as String?,
      categoryColor: data['categoryColor'] as String?,
      categoryIcon: data['categoryIcon'] as String?,
      alarmAt: (data['alarmAt'] as Timestamp?)?.toDate(),
      alarmId: (data['alarmId'] as num?)?.toInt(),
    );
  }
}
