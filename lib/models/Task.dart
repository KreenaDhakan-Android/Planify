import 'package:flutter/material.dart';

class _Undefined {
  const _Undefined();
}

const _undefined = _Undefined();

/// A single task, mapped directly to a row in the `tasks` SQLite table.
class Task {
  final int? id; // null until saved to the DB, then SQLite assigns it
  final String title;
  final String description;
  final DateTime date; // stored as an ISO-8601 string "yyyy-MM-dd"
  final TimeOfDay time; // stored as "HH:mm" string
  final String priority; // 'Low' | 'Medium' | 'High'
  final String category; // 'Work' | 'Personal' | 'Study' | 'Health' ...
  final bool reminder;
  final bool isDone;
  final DateTime? completedAt; // null until task is marked done

  const Task({
    this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.time,
    required this.priority,
    required this.category,
    this.reminder = true,
    this.isDone = false,
    this.completedAt,
  });

  // ── DB (de)serialization ──────────────────────────────────

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'date': _dateToString(date),
      'time': _timeToString(time),
      'priority': priority,
      'category': category,
      'reminder': reminder ? 1 : 0,
      'isDone': isDone ? 1 : 0,
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  factory Task.fromMap(Map<String, Object?> map) {
    return Task(
      id: map['id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      date: _dateFromString(map['date'] as String),
      time: _timeFromString(map['time'] as String),
      priority: map['priority'] as String,
      category: map['category'] as String,
      reminder: (map['reminder'] as int) == 1,
      isDone: (map['isDone'] as int) == 1,
      completedAt: map['completedAt'] != null
          ? DateTime.parse(map['completedAt'] as String)
          : null,
    );
  }

  Task copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? date,
    TimeOfDay? time,
    String? priority,
    String? category,
    bool? reminder,
    bool? isDone,
    Object? completedAt = _undefined,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      date: date ?? this.date,
      time: time ?? this.time,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      reminder: reminder ?? this.reminder,
      isDone: isDone ?? this.isDone,
      completedAt: completedAt == _undefined
          ? this.completedAt
          : completedAt as DateTime?,
    );
  }

  /// Full timestamp string, e.g. "2026-08-01T14:30:00", for comparison
  /// against completedAt in SQL queries.
  String get dueDateTimeString =>
      '${_dateToString(date)}T${_timeToString(time)}:00';

  static String _dateToString(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime _dateFromString(String s) {
    final parts = s.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }

  static String _timeToString(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  static TimeOfDay _timeFromString(String s) {
    final parts = s.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }
}