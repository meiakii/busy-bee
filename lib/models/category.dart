import 'package:cloud_firestore/cloud_firestore.dart';

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.color,
    required this.icon,
    required this.order,
    required this.isDefault,
  });

  final String id;
  final String name;
  final String color;
  final String icon;
  final int order;
  final bool isDefault;

  factory Category.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Category(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      color: (data['color'] as String?) ?? '#A8D5E5',
      icon: (data['icon'] as String?) ?? '📌',
      order: (data['order'] as num?)?.toInt() ?? 0,
      isDefault: (data['isDefault'] as bool?) ?? false,
    );
  }
}
