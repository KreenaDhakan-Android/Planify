
import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';
import 'package:planify/database_helper/DatabaseHelper.dart';
import 'package:planify/models/Task.dart';
import 'package:share_plus/share_plus.dart';
import 'package:planify/service/notification_service.dart';

const Color kPrimaryYellow = AppColors.primary;
const Color kBg = AppColors.background;
const Color kTextDark = AppColors.textPrimary;
const Color kTextGrey = AppColors.textSecondary;

/// Shows every task stored in SQLite, grouped by date (most recent first
/// within "upcoming", overdue tasks separated out at the top).
class AllTasksScreen extends StatefulWidget {
  const AllTasksScreen({super.key});

  @override
  State<AllTasksScreen> createState() => _AllTasksScreenState();
}

enum _TaskFilter { all, pending, completed }

class _AllTasksScreenState extends State<AllTasksScreen> {
  List<Task> _tasks = [];
  bool _loading = true;
  _TaskFilter _filter = _TaskFilter.all;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() => _loading = true);
    final tasks = await DatabaseHelper.instance.getAllTasks();
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  Future<void> _toggleDone(Task task) async {
    if (!task.isDone) {
      // Marking complete — stamps completedAt with now
      await DatabaseHelper.instance.markTaskComplete(task);
    } else {
      // Un-marking — clear isDone and completedAt
      final updated = task.copyWith(isDone: false, completedAt: null);
      await DatabaseHelper.instance.updateTask(updated);

      // remove old reminder
      await NotificationService.instance.cancelTaskNotifications(task.id!);

      // create new reminder
      await NotificationService.instance.scheduleTaskNotification(
        notificationId: task.id!,
        title: updated.title,
        body: updated.description,
        date: updated.date,
        time: updated.time,
      );
    }

    _loadTasks();
  }

  Future<void> _deleteTask(Task task) async {
    if (task.id == null) return;
    await DatabaseHelper.instance.deleteTask(task.id!);
    _loadTasks();
  }

  Future<void> _showDeleteDialog(Task task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text("Delete Task"),
        content: Text(
          "Are you sure you want to delete '${task.title}'?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              "Delete",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      _deleteTask(task);
    }
  }

  Future<void> _shareTask(Task task) async {
    final message = '''
📌 Task: ${task.title}

📝 Description:
${task.description.isEmpty ? "No description" : task.description}

📂 Category: ${task.category}
🚩 Priority: ${task.priority}

📅 Date: ${task.date.day}/${task.date.month}/${task.date.year}
⏰ Time: ${task.time.format(context)}

Shared from Planify
''';

    await Share.share(message);
  }

  List<Task> get _filteredTasks {
    switch (_filter) {
      case _TaskFilter.pending:
        return _tasks.where((t) => !t.isDone).toList();
      case _TaskFilter.completed:
        return _tasks.where((t) => t.isDone).toList();
      case _TaskFilter.all:
        return _tasks;
    }
  }

  /// Groups tasks by their date, sorted chronologically. Returns a list of
  /// (date, tasksOnThatDate) pairs, each already sorted by time.
  List<MapEntry<DateTime, List<Task>>> get _groupedTasks {
    final Map<DateTime, List<Task>> groups = {};
    for (final task in _filteredTasks) {
      final key = DateTime(task.date.year, task.date.month, task.date.day);
      groups.putIfAbsent(key, () => []).add(task);
    }

    for (final list in groups.values) {
      list.sort((a, b) {
        final aMin = a.time.hour * 60 + a.time.minute;
        final bMin = b.time.hour * 60 + b.time.minute;
        return aMin.compareTo(bMin);
      });
    }

    final entries = groups.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return entries;
  }

  String _formatGroupHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final yesterday = today.subtract(const Duration(days: 1));

    if (date == today) return 'Today';
    if (date == tomorrow) return 'Tomorrow';
    if (date == yesterday) return 'Yesterday';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    const weekdays = [
      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
    ];
    return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'High':
        return const Color(0xFFEF5A5A);
      case 'Medium':
        return const Color(0xFFF5A623);
      default:
        return const Color(0xFF3DBE7B);
    }
  }

  Widget _pickerTile({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: kPrimaryYellow),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 13, color: kTextDark),
              ),
            ),
            Text(
              value,
              style: const TextStyle(fontSize: 13, color: kTextGrey),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 16, color: kTextGrey),
          ],
        ),
      ),
    );
  }

  // ---------- Edit task dialog ----------
  Future<void> _showEditDialog(Task task) async {
    final titleController = TextEditingController(text: task.title);
    final descController = TextEditingController(text: task.description);
    String category = task.category;
    String priority = task.priority;
    DateTime selectedDate = task.date;
    TimeOfDay selectedTime = task.time;

    Future<void> pickOption({
      required BuildContext sheetContext,
      required List<String> options,
      required String selected,
      required ValueChanged<String> onPicked,
    }) async {
      final picked = await showModalBottomSheet<String>(
        context: sheetContext,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: options
                .map(
                  (o) => ListTile(
                title: Text(o),
                trailing: o == selected
                    ? const Icon(Icons.check, color: kPrimaryYellow)
                    : null,
                onTap: () => Navigator.pop(sheetContext, o),
              ),
            )
                .toList(),
          ),
        ),
      );

      if (picked != null) onPicked(picked);
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Edit Task',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: kTextDark,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descController,
                      decoration:
                      const InputDecoration(labelText: 'Description'),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    _pickerTile(
                      icon: Icons.folder_outlined,
                      label: 'Category',
                      value: category,
                      onTap: () => pickOption(
                        sheetContext: context,
                        options: const ['Work', 'Personal', 'Study', 'Health'],
                        selected: category,
                        onPicked: (val) =>
                            setDialogState(() => category = val),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _pickerTile(
                      icon: Icons.flag_outlined,
                      label: 'Priority',
                      value: priority,
                      onTap: () => pickOption(
                        sheetContext: context,
                        options: const ['Low', 'Medium', 'High'],
                        selected: priority,
                        onPicked: (val) =>
                            setDialogState(() => priority = val),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(
                              '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) {
                                setDialogState(
                                      () => selectedDate = picked,
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.access_time, size: 16),
                            label: Text(
                              selectedTime.format(context),
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: selectedTime,
                              );
                              if (picked != null) {
                                setDialogState(
                                      () => selectedTime = picked,
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: kTextGrey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryYellow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () async {
                    final newTitle = titleController.text.trim();
                    if (newTitle.isEmpty) return;

                    final updated = task.copyWith(
                      title: newTitle,
                      description: descController.text.trim(),
                      category: category,
                      priority: priority,
                      date: selectedDate,
                      time: selectedTime,
                    );
                    await DatabaseHelper.instance.updateTask(updated);

                    // Remove old notification
                    if (task.id != null) {
                      await NotificationService.instance
                          .cancelNotification(task.id!);
                    }

                    // Add new notification with updated date/time
                    if (updated.reminder && updated.id != null) {
                      await NotificationService.instance
                          .scheduleTaskNotification(
                        notificationId: updated.id!,
                        title: updated.title,
                        body: updated.description.isEmpty
                            ? "It's time for your task."
                            : updated.description,
                        date: updated.date,
                        time: updated.time,
                      );
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text(
                    'Save',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      _loadTasks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groupedTasks;

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            _buildFilterChips(),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : groups.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                onRefresh: _loadTasks,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final entry = groups[index];
                    return _buildDateGroup(entry.key, entry.value);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(
              Icons.arrow_back_ios_new,
              size: 20,
              color: kTextDark,
            ),
          ),
          const Text(
            'All Tasks',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: kTextDark,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: kTextDark),
            onPressed: _loadTasks,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    Widget chip(String label, _TaskFilter value) {
      final selected = _filter == value;
      return GestureDetector(
        onTap: () => setState(() => _filter = value),
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? kPrimaryYellow : Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.buttonText : kTextGrey,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          chip('All', _TaskFilter.all),
          chip('Pending', _TaskFilter.pending),
          chip('Completed', _TaskFilter.completed),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.task_alt, size: 48, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            'No tasks yet',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildDateGroup(DateTime date, List<Task> tasks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 4),
            child: Text(
              _formatGroupHeader(date),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: kTextGrey,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: List.generate(tasks.length, (i) {
                final task = tasks[i];
                return Column(
                  children: [
                    _buildTaskTile(task),
                    if (i != tasks.length - 1)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: Colors.grey.shade100,
                      ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskTile(Task task) {
    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _deleteTask(task),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete_outline, color: Colors.redAccent),
      ),
      child: GestureDetector(
        onLongPress: () => _showDeleteDialog(task),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => _toggleDone(task),
                child: Icon(
                  task.isDone ? Icons.check_circle : Icons.circle_outlined,
                  color: task.isDone
                      ? const Color(0xFF3DBE7B)
                      : kPrimaryYellow,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        decoration:
                        task.isDone ? TextDecoration.lineThrough : null,
                        color: task.isDone ? kTextGrey : kTextDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _tagChip(
                          task.category,
                          kPrimaryYellow.withOpacity(0.1),
                          kPrimaryYellow,
                        ),
                        const SizedBox(width: 6),
                        _tagChip(
                          task.priority,
                          _priorityColor(task.priority).withOpacity(0.1),
                          _priorityColor(task.priority),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    task.time.format(context),
                    style: const TextStyle(
                      fontSize: 12,
                      color: kTextGrey,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () => _shareTask(task),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.share_outlined,
                            size: 18,
                            color: kPrimaryYellow,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _showEditDialog(task),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: kTextGrey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tagChip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
