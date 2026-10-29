import 'package:flutter/material.dart';

/// A task category — either one of the 5 built-in defaults (Work, Study,
/// Personal, Health, Other) or a custom one the user created.
class Category {
  final int id;
  final String name;
  final String iconKey;
  final Color color;
  final bool isDefault;

  Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.color,
    required this.isDefault,
  });

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as int,
      name: map['name'] as String,
      iconKey: map['iconKey'] as String,
      color: Color(map['colorValue'] as int),
      isDefault: (map['isDefault'] as int) == 1,
    );
  }

  /// Custom categories always use a generic label icon — this avoids
  /// storing arbitrary IconData (which breaks under Flutter's icon
  /// tree-shaking in release builds). Default categories keep their
  /// original distinct icons.
  IconData get icon {
    switch (iconKey) {
      case 'work':
        return Icons.work_outline;
      case 'study':
        return Icons.menu_book_outlined;
      case 'personal':
        return Icons.person_outline;
      case 'health':
        return Icons.favorite_border;
      case 'other':
        return Icons.sell_outlined;
      case 'custom':
      default:
        return Icons.label_outline;
    }
  }
}