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
    if (mounted) {
      setState(() => _loading = true);
    }

    final tasks = await DatabaseHelper.instance.getAllTasks();

    if (!mounted) return;

    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  Future<void> _toggleDone(Task task) async {
    if (task.id == null) return;

    if (!task.isDone) {
      await DatabaseHelper.instance.markTaskComplete(task);
      await NotificationService.instance.cancelTaskNotifications(task.id!);
    } else {
      final updated = task.copyWith(isDone: false, completedAt: null);

      await DatabaseHelper.instance.updateTask(updated);

      await NotificationService.instance.cancelTaskNotifications(task.id!);

      if (updated.reminder) {
        await NotificationService.instance.scheduleTaskNotification(
          notificationId: task.id!,
          title: updated.title,
          body: updated.description.isEmpty
              ? "It's time for your task."
              : updated.description,
          date: updated.date,
          time: updated.time,
        );
      }
    }

    await _loadTasks();
  }

  Future<void> _deleteTask(Task task) async {
    if (task.id == null) return;

    await DatabaseHelper.instance.deleteTask(task.id!);
    await NotificationService.instance.cancelTaskNotifications(task.id!);

    await _loadTasks();
  }

  Future<void> _showDeleteDialog(Task task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Delete Task?',
          style: TextStyle(fontWeight: FontWeight.bold, color: kTextDark),
        ),
        content: Text(
          "Are you sure you want to delete '${task.title}'?",
          style: const TextStyle(color: kTextGrey, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: kTextGrey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _deleteTask(task);
    }
  }

  Future<void> _shareTask(Task task) async {
    final message =
        '''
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
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return '${weekdays[date.weekday - 1]}, '
        '${date.day} ${months[date.month - 1]}';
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
    return Material(
      color: const Color(0xFFFFFDF5),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFEDE7D4)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: kTextDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    color: kTextDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: kTextGrey),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: kTextGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }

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
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: options.map((option) {
                final isSelected = option == selected;

                return ListTile(
                  title: Text(
                    option,
                    style: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: kTextDark,
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: kPrimaryYellow,
                        )
                      : null,
                  onTap: () => Navigator.pop(sheetContext, option),
                );
              }).toList(),
            ),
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
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Text(
                'Edit Task',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: kTextDark,
                  fontSize: 20,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: 'Title',
                        prefixIcon: const Icon(Icons.task_alt_rounded),
                        filled: true,
                        fillColor: const Color(0xFFFFFDF5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: descController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        prefixIcon: const Icon(Icons.notes_rounded),
                        filled: true,
                        fillColor: const Color(0xFFFFFDF5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _pickerTile(
                      icon: Icons.folder_open_rounded,
                      label: 'Category',
                      value: category,
                      onTap: () => pickOption(
                        sheetContext: context,
                        options: const ['Work', 'Personal', 'Study', 'Health'],
                        selected: category,
                        onPicked: (value) {
                          setDialogState(() => category = value);
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    _pickerTile(
                      icon: Icons.flag_rounded,
                      label: 'Priority',
                      value: priority,
                      onTap: () => pickOption(
                        sheetContext: context,
                        options: const ['Low', 'Medium', 'High'],
                        selected: priority,
                        onPicked: (value) {
                          setDialogState(() => priority = value);
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(
                              Icons.calendar_month_rounded,
                              size: 17,
                            ),
                            label: Text(
                              '${selectedDate.day}/'
                              '${selectedDate.month}/'
                              '${selectedDate.year}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: kTextDark,
                              side: const BorderSide(color: Color(0xFFEDE7D4)),
                              padding: const EdgeInsets.symmetric(
                                vertical: 13,
                                horizontal: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                                builder: (context, child) {
                                  return Theme(
                                    data: Theme.of(context).copyWith(
                                      colorScheme: const ColorScheme.light(
                                        primary: kPrimaryYellow,
                                        onPrimary: kTextDark,
                                        surface: Colors.white,
                                        onSurface: kTextDark,
                                      ),
                                    ),
                                    child: child!,
                                  );
                                },
                              );

                              if (picked != null) {
                                setDialogState(() {
                                  selectedDate = picked;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(
                              Icons.access_time_rounded,
                              size: 17,
                            ),
                            label: Text(
                              selectedTime.format(context),
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: kTextDark,
                              side: const BorderSide(color: Color(0xFFEDE7D4)),
                              padding: const EdgeInsets.symmetric(
                                vertical: 13,
                                horizontal: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: selectedTime,
                              );

                              if (picked != null) {
                                setDialogState(() {
                                  selectedTime = picked;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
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
                    foregroundColor: AppColors.buttonText,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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

                    if (task.id != null) {
                      await NotificationService.instance
                          .cancelTaskNotifications(task.id!);
                    }

                    if (updated.reminder &&
                        !updated.isDone &&
                        updated.id != null) {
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

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext, true);
                    }
                  },
                  child: const Text(
                    'Save Changes',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    descController.dispose();

    if (result == true) {
      await _loadTasks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groupedTasks;

    final total = _tasks.length;
    final completed = _tasks.where((task) => task.isDone).length;
    final pending = total - completed;

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            _buildSummary(total, pending, completed),
            _buildFilterChips(),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: kPrimaryYellow),
                    )
                  : groups.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      color: kPrimaryYellow,
                      onRefresh: _loadTasks,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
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
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
      child: Row(
        children: [
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.pop(context),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: kTextDark,
                  size: 21,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All Tasks',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: kTextDark,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Keep your day organized',
                  style: TextStyle(fontSize: 12, color: kTextGrey),
                ),
              ],
            ),
          ),
          Material(
            color: kPrimaryYellow.withOpacity(0.20),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _loadTasks,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.refresh_rounded, color: kTextDark, size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(int total, int pending, int completed) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFE680), Color(0xFFFFC928), Color(0xFFFFB800)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: kPrimaryYellow.withOpacity(0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 20, color: kTextDark),
              SizedBox(width: 8),
              Text(
                'Your productivity',
                style: TextStyle(
                  color: kTextDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _summaryItem(
                  value: '$total',
                  label: 'Total tasks',
                  icon: Icons.checklist_rounded,
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: kTextDark.withOpacity(0.15),
              ),
              Expanded(
                child: _summaryItem(
                  value: '$pending',
                  label: 'Pending',
                  icon: Icons.pending_actions_rounded,
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: kTextDark.withOpacity(0.15),
              ),
              Expanded(
                child: _summaryItem(
                  value: '$completed',
                  label: 'Completed',
                  icon: Icons.task_alt_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem({
    required String value,
    required String label,
    required IconData icon,
  }) {
    return Column(
      children: [
        Icon(icon, size: 19, color: kTextDark),
        const SizedBox(height: 7),
        Text(
          value,
          style: const TextStyle(
            fontSize: 23,
            height: 1,
            fontWeight: FontWeight.w800,
            color: kTextDark,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            color: kTextDark.withOpacity(0.75),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChips() {
    Widget chip(String label, _TaskFilter value) {
      final selected = _filter == value;

      final count = switch (value) {
        _TaskFilter.all => _tasks.length,
        _TaskFilter.pending => _tasks.where((task) => !task.isDone).length,
        _TaskFilter.completed => _tasks.where((task) => task.isDone).length,
      };

      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _filter = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            decoration: BoxDecoration(
              color: selected ? kPrimaryYellow : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? kPrimaryYellow : const Color(0xFFEDE7D4),
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: kPrimaryYellow.withOpacity(0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: kTextDark,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withOpacity(0.65)
                        : const Color(0xFFF5F3EB),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: kTextDark,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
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
    final isFiltered = _filter != _TaskFilter.all;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: kPrimaryYellow.withOpacity(0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isFiltered ? Icons.filter_list_rounded : Icons.task_alt_rounded,
                size: 46,
                color: kTextDark,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              isFiltered ? 'No ${_filter.name} tasks' : 'No tasks yet',
              style: const TextStyle(
                color: kTextDark,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? 'Try another filter to see your tasks.'
                  : 'Your tasks will appear here when you add them.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kTextGrey,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateGroup(DateTime date, List<Task> tasks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 3, right: 3),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    color: kPrimaryYellow,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 9),
                Text(
                  _formatGroupHeader(date),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: kTextDark,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: kPrimaryYellow.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${tasks.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: kTextDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFEFEBDf)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.035),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                children: List.generate(tasks.length, (index) {
                  final task = tasks[index];

                  return Column(
                    children: [
                      _buildTaskTile(task),
                      if (index != tasks.length - 1)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          indent: 16,
                          endIndent: 16,
                          color: Color(0xFFF0EEE7),
                        ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskTile(Task task) {
    final priorityColor = _priorityColor(task.priority);

    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                title: const Text(
                  'Delete Task?',
                  style: TextStyle(
                    color: kTextDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                content: Text(
                  'Delete "${task.title}" permanently?',
                  style: const TextStyle(color: kTextGrey),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: kTextGrey),
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) => _deleteTask(task),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        color: const Color(0xFFFFEEEE),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.redAccent,
          size: 26,
        ),
      ),
      child: GestureDetector(
        onLongPress: () => _showDeleteDialog(task),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _toggleDone(task),
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 25,
                    height: 25,
                    decoration: BoxDecoration(
                      color: task.isDone
                          ? const Color(0xFF3DBE7B)
                          : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: task.isDone
                            ? const Color(0xFF3DBE7B)
                            : kPrimaryYellow,
                        width: 2,
                      ),
                    ),
                    child: task.isDone
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 17,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        decoration: task.isDone
                            ? TextDecoration.lineThrough
                            : null,
                        color: task.isDone ? kTextGrey : kTextDark,
                      ),
                    ),
                    if (task.description.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        task.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          height: 1.4,
                          color: kTextGrey,
                        ),
                      ),
                    ],
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _tagChip(
                          task.category,
                          const Color(0xFFFFF4CC),
                          const Color(0xFF8A6500),
                        ),
                        _tagChip(
                          task.priority,
                          priorityColor.withOpacity(0.12),
                          priorityColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _smallAction(
                          icon: Icons.share_outlined,
                          tooltip: 'Share task',
                          onTap: () => _shareTask(task),
                        ),
                        const SizedBox(width: 8),
                        _smallAction(
                          icon: Icons.edit_outlined,
                          tooltip: 'Edit task',
                          onTap: () => _showEditDialog(task),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF9E8),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      task.time.format(context),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: kTextDark,
                      ),
                    ),
                  ),
                  if (task.reminder) ...[
                    const SizedBox(height: 7),
                    const Icon(
                      Icons.notifications_active_outlined,
                      size: 16,
                      color: kTextGrey,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _smallAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFFFFF8E3),
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: SizedBox(
            width: 32,
            height: 30,
            child: Icon(icon, size: 16, color: kTextDark),
          ),
        ),
      ),
    );
  }

  Widget _tagChip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, color: fg, fontWeight: FontWeight.w700),
      ),
    );
  }
}
