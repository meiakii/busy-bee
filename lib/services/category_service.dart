import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category.dart';
import 'task_service.dart';

class _DefaultSeed {
  const _DefaultSeed(this.name, this.color, this.icon);
  final String name;
  final String color;
  final String icon;
}

const List<_DefaultSeed> _defaults = [
  _DefaultSeed('Work', '#A8D5E5', '💼'),
  _DefaultSeed('School', '#D4B5E8', '📚'),
  _DefaultSeed('Work 2', '#F5C985', '☕'),
  _DefaultSeed('Student Gov', '#F5C2C7', '🏛️'),
];

class CategoryService {
  CategoryService(this._uid);
  final String _uid;

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .collection('categories');

  Stream<List<Category>> watchCategories() {
    return _col
        .orderBy('order')
        .snapshots()
        .map((s) => s.docs.map(Category.fromDoc).toList());
  }

  Future<void> ensureDefaults() async {
    final snap = await _col.limit(1).get();
    if (snap.docs.isNotEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < _defaults.length; i++) {
      final d = _defaults[i];
      batch.set(_col.doc(), {
        'name': d.name,
        'color': d.color,
        'icon': d.icon,
        'order': i,
        'isDefault': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> addCategory({
    required String name,
    required String color,
    required String icon,
  }) async {
    final snap = await _col.orderBy('order', descending: true).limit(1).get();
    final nextOrder = snap.docs.isEmpty
        ? 0
        : ((snap.docs.first.data()['order'] as num?)?.toInt() ?? 0) + 1;
    await _col.add({
      'name': name,
      'color': color,
      'icon': icon,
      'order': nextOrder,
      'isDefault': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCategory(
    String id, {
    required String name,
    required String color,
    required String icon,
  }) {
    return _col.doc(id).update({
      'name': name,
      'color': color,
      'icon': icon,
    });
  }

  Future<void> deleteCategory(String id) {
    return _col.doc(id).delete();
  }
}

final categoryServiceProvider = Provider<CategoryService?>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return null;
  return CategoryService(user.uid);
});

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  final service = ref.watch(categoryServiceProvider);
  if (service == null) return Stream.value(const <Category>[]);
  return service.watchCategories();
});
