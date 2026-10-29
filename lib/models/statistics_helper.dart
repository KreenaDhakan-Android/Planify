import 'package:flutter/material.dart';
import 'package:planify/database_helper/DatabaseHelper.dart';
import 'package:planify/models/Task.dart';

class StatisticsData {
  final int totalTasks;
  final int completedTasks;
  final int pendingTasks;
  final int overdueTasks;
  final double progress;

  final Map<String, int> weeklyData;
  final Map<String, int> categoryData;

  StatisticsData({
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.overdueTasks,
    required this.progress,
    required this.weeklyData,
    required this.categoryData,
  });
}

class StatisticsHelper {
  static Future<StatisticsData> getStatistics({String timeframe = 'overview'}) async {
    final allTasks = await DatabaseHelper.instance.getAllTasks();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // 1. Filter tasks according to the selected timeframe
    List<Task> filteredTasks = allTasks.where((task) {
      final taskDate = DateTime(task.date.year, task.date.month, task.date.day);

      switch (timeframe.toLowerCase()) {
        case 'daily':
        // Current day only
          return taskDate.isAtSameMomentAs(today);

        case 'weekly':
        // Current week (Monday to Sunday)
          final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
          final endOfWeek = startOfWeek.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
          return taskDate.isAfter(startOfWeek.subtract(const Duration(seconds: 1))) &&
              taskDate.isBefore(endOfWeek);

        case 'monthly':
        // Current month
          return taskDate.year == now.year && taskDate.month == now.month;

        case 'overview':
        default:
        // All-time tasks
          return true;
      }
    }).toList();

    int total = filteredTasks.length;
    int completed = filteredTasks.where((e) => e.isDone).length;
    int pending = filteredTasks.where((e) => !e.isDone).length;

    int overdue = filteredTasks.where((task) {
      return !task.isDone &&
          DateTime(
            task.date.year,
            task.date.month,
            task.date.day,
            task.time.hour,
            task.time.minute,
          ).isBefore(now);
    }).length;

    double progress = total == 0 ? 0 : (completed / total) * 100;

    // 2. Generate period-appropriate chart labels
    Map<String, int> chartData = {};

    if (timeframe.toLowerCase() == 'daily') {
      // 24-hour breakdown grouped by 4-hour intervals
      chartData = {
        '12AM': 0,
        '4AM': 0,
        '8AM': 0,
        '12PM': 0,
        '4PM': 0,
        '8PM': 0,
      };

      for (Task task in filteredTasks) {
        if (task.completedAt != null) {
          int hour = task.completedAt!.hour;
          if (hour < 4) chartData['12AM'] = chartData['12AM']! + 1;
          else if (hour < 8) chartData['4AM'] = chartData['4AM']! + 1;
          else if (hour < 12) chartData['8AM'] = chartData['8AM']! + 1;
          else if (hour < 16) chartData['12PM'] = chartData['12PM']! + 1;
          else if (hour < 20) chartData['4PM'] = chartData['4PM']! + 1;
          else chartData['8PM'] = chartData['8PM']! + 1;
        }
      }
    } else if (timeframe.toLowerCase() == 'monthly') {
      // 4-week breakdown of the month
      chartData = {
        'W1': 0,
        'W2': 0,
        'W3': 0,
        'W4': 0,
      };

      for (Task task in filteredTasks) {
        if (task.completedAt != null) {
          int day = task.completedAt!.day;
          if (day <= 7) chartData['W1'] = chartData['W1']! + 1;
          else if (day <= 14) chartData['W2'] = chartData['W2']! + 1;
          else if (day <= 21) chartData['W3'] = chartData['W3']! + 1;
          else chartData['W4'] = chartData['W4']! + 1;
        }
      }
    } else {
      // Weekly & Overview: Monday through Sunday
      chartData = {
        'Mon': 0,
        'Tue': 0,
        'Wed': 0,
        'Thu': 0,
        'Fri': 0,
        'Sat': 0,
        'Sun': 0,
      };

      for (Task task in filteredTasks) {
        if (task.completedAt != null) {
          switch (task.completedAt!.weekday) {
            case DateTime.monday:
              chartData['Mon'] = chartData['Mon']! + 1;
              break;
            case DateTime.tuesday:
              chartData['Tue'] = chartData['Tue']! + 1;
              break;
            case DateTime.wednesday:
              chartData['Wed'] = chartData['Wed']! + 1;
              break;
            case DateTime.thursday:
              chartData['Thu'] = chartData['Thu']! + 1;
              break;
            case DateTime.friday:
              chartData['Fri'] = chartData['Fri']! + 1;
              break;
            case DateTime.saturday:
              chartData['Sat'] = chartData['Sat']! + 1;
              break;
            case DateTime.sunday:
              chartData['Sun'] = chartData['Sun']! + 1;
              break;
          }
        }
      }
    }

    // 3. Category Breakdown for filtered tasks
    Map<String, int> category = {};
    for (Task task in filteredTasks) {
      category[task.category] = (category[task.category] ?? 0) + 1;
    }

    return StatisticsData(
      totalTasks: total,
      completedTasks: completed,
      pendingTasks: pending,
      overdueTasks: overdue,
      progress: progress,
      weeklyData: chartData,
      categoryData: category,
    );
  }
}