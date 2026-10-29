
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:planify/models/Task.dart';
import 'package:planify/database_helper/DatabaseHelper.dart';
import 'package:planify/service/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:planify/core/constants/app_colors.dart';

// Reuse the same palette as the home screen
const Color kPrimaryYellow = AppColors.primary;
const Color kBg = AppColors.background;
const Color kTextDark = AppColors.textPrimary;
const Color kTextGrey = AppColors.textSecondary;

// Sentinel value returned by the category bottom sheet when the user
// taps "New Category" instead of picking an existing one.
const String _kAddNewCategorySentinel = '__add_new_category__';

class AddTaskScreen extends StatefulWidget {
  // Optionally pass the date the user tapped on the calendar so the
  // add-task form opens pre-filled to that day.
  final DateTime? initialDate;

  const AddTaskScreen({super.key, this.initialDate});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

  late DateTime _date;
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  String _priority = 'Medium';
  String _category = 'Work';
  bool _reminderOn = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // ── Visual helpers ───────────────────────────────────────────

  Color _priorityColor(String p) {
    switch (p) {
      case 'High':
        return const Color(0xFFE53935);
      case 'Low':
        return const Color(0xFF43A047);
      default:
        return const Color(0xFFFB8C00);
    }
  }

  List<BoxShadow> get _softShadow => [
    BoxShadow(
      color: AppColors.shadow,
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  Widget _sheetHandle() {
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 6),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: kTextGrey.withOpacity(0.35),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget _sheetTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: kTextDark,
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: kTextGrey.withOpacity(0.9),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );

    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  Future<void> _pickPriority() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (_) => _buildOptionSheet(
        ['Low', 'Medium', 'High'],
        _priority,
      ),
    );

    if (picked != null) {
      setState(() => _priority = picked);
    }
  }

  // ── Category picking — reads from the DB ────────────────────

  Future<void> _pickCategory() async {
    final categories =
    await DatabaseHelper.instance.getAllCategories();

    final names = categories.map((c) => c.name).toList();

    if (!mounted) return;

    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (_) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _sheetHandle(),
              _sheetTitle('Select Category'),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: names
                        .map(
                          (o) => ListTile(
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color:
                            kPrimaryYellow.withOpacity(0.15),
                            borderRadius:
                            BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.folder_outlined,
                            size: 18,
                            color: kPrimaryYellow,
                          ),
                        ),
                        title: Text(
                          o,
                          style: TextStyle(
                            color: kTextDark,
                            fontWeight: o == _category
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        trailing: o == _category
                            ? const Icon(
                          Icons.check_circle,
                          color: kPrimaryYellow,
                        )
                            : null,
                        onTap: () =>
                            Navigator.pop(context, o),
                      ),
                    )
                        .toList(),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: kPrimaryYellow.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_circle_outline,
                    size: 18,
                    color: kPrimaryYellow,
                  ),
                ),
                title: const Text(
                  'New Category',
                  style: TextStyle(
                    color: kPrimaryYellow,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () => Navigator.pop(
                  context,
                  _kAddNewCategorySentinel,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );

    if (picked == null) return;

    if (picked == _kAddNewCategorySentinel) {
      final newName = await _showAddCategoryDialog();

      if (newName != null && newName.isNotEmpty) {
        if (!mounted) return;
        setState(() => _category = newName);
      }
      return;
    }

    if (!mounted) return;
    setState(() => _category = picked);
  }

  // Small inline dialog for creating categories.

  Future<String?> _showAddCategoryDialog() async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'New Category',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: kTextDark,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'e.g. Fitness, Finance, Travel',
              hintStyle: const TextStyle(
                color: kTextGrey,
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.folder_outlined,
                color: kPrimaryYellow,
                size: 20,
              ),
              filled: true,
              fillColor: kBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: kPrimaryYellow,
                  width: 1.5,
                ),
              ),
            ),
          ),
          actionsPadding:
          const EdgeInsets.fromLTRB(16, 0, 16, 12),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryYellow,
                foregroundColor: AppColors.buttonText,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                final trimmed = controller.text.trim();

                if (trimmed.isEmpty) return;

                final exists =
                await DatabaseHelper.instance.categoryExists(
                  trimmed,
                );

                if (exists) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'That category already exists',
                        ),
                      ),
                    );
                  }
                  return;
                }

                await DatabaseHelper.instance.insertCategory(
                  trimmed,
                );

                if (context.mounted) {
                  Navigator.pop(context, trimmed);
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    controller.dispose();
    return result;
  }

  Widget _buildOptionSheet(
      List<String> options,
      String selected,
      ) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _sheetHandle(),
          _sheetTitle('Select Priority'),
          ...options.map(
                (o) => ListTile(
              leading: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _priorityColor(o).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.flag_rounded,
                  size: 18,
                  color: _priorityColor(o),
                ),
              ),
              title: Text(
                o,
                style: TextStyle(
                  color: kTextDark,
                  fontWeight: o == selected
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
              trailing: o == selected
                  ? const Icon(
                Icons.check_circle,
                color: kPrimaryYellow,
              )
                  : null,
              onTap: () => Navigator.pop(context, o),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  String get _formattedDate {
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

    return '${_date.day} ${months[_date.month - 1]} ${_date.year}';
  }

  String get _formattedTime => _time.format(context);

  // ── Save to SQLite + schedule notifications ────────────────

  Future<void> _handleAddTask() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a task title'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final task = Task(
      title: _titleController.text.trim(),
      description: _descController.text.trim(),
      date: _date,
      time: _time,
      priority: _priority,
      category: _category,
      reminder: _reminderOn,
    );

    try {
      // Save the task to SQLite first.
      final int taskId =
      await DatabaseHelper.instance.insertTask(task);

      if (_reminderOn) {
        bool granted =
        await NotificationService.instance.hasPermission();

        if (!granted) {
          granted = await _askNotificationPermission();
        }

        if (granted) {
          try {
            // FIX: Check exact-alarm permission even when
            // normal notification permission was already granted.
            final exactAlarmGranted =
            await NotificationService.instance
                .ensureExactAlarmPermission();

            if (!exactAlarmGranted) {
              throw StateError(
                'Exact alarm permission not granted.',
              );
            }

            // Schedules notifications 5 minutes before
            // and at the actual task time.
            await NotificationService.instance
                .scheduleTaskNotification(
              notificationId: taskId,
              title: task.title,
              body: task.description.isEmpty
                  ? "It's time for your task."
                  : task.description,
              date: task.date,
              time: task.time,
            );

            debugPrint(
              "Task notification scheduling completed.",
            );
          } on PlatformException catch (e) {
            debugPrint(
              "Reminder scheduling error: ${e.code} ${e.message}",
            );

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    e.code == 'exact_alarms_not_permitted'
                        ? 'Task saved, but the reminder could not be set. '
                        'Allow "Alarms & reminders" for Planify in app settings.'
                        : 'Task saved, but the reminder could not be set.',
                  ),
                ),
              );
            }
          } catch (e, stackTrace) {
            debugPrint(
              "Reminder scheduling error: $e",
            );
            debugPrintStack(stackTrace: stackTrace);

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Task saved, but the reminder could not be set. '
                        'Check notification and Alarms & reminders permissions.',
                  ),
                ),
              );
            }
          }
        } else {
          debugPrint(
            "Notification permission not granted.",
          );
        }
      }

      if (!mounted) return;

      // Pop with true so the calling screen refreshes.
      Navigator.pop(context, true);
    } catch (e, stackTrace) {
      debugPrint("ERROR: $e");
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                ),
                children: [
                  const SizedBox(height: 8),
                  _sectionLabel('Task details'),
                  _buildTextField(
                    controller: _titleController,
                    hint: 'Task title',
                    icon: Icons.edit_outlined,
                    bold: true,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _descController,
                    hint: 'Task description (optional)',
                    icon: Icons.notes_rounded,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 22),
                  _sectionLabel('Schedule & options'),
                  _buildOptionsCard(),
                  const SizedBox(height: 28),
                  _buildAddButton(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Top bar ----------

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 12,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                boxShadow: _softShadow,
              ),
              child: const Icon(
                Icons.close,
                color: kTextDark,
                size: 20,
              ),
            ),
          ),
          const Text(
            'Add New Task',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: kTextDark,
              letterSpacing: 0.2,
            ),
          ),
          GestureDetector(
            onTap: _saving ? null : _handleAddTask,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: kPrimaryYellow,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: kPrimaryYellow.withOpacity(0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: _saving
                  ? const Padding(
                padding: EdgeInsets.all(10),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.buttonText,
                ),
              )
                  : const Icon(
                Icons.check,
                color: AppColors.buttonText,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Text fields ----------

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    bool bold = false,
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: _softShadow,
      ),
      child: Row(
        crossAxisAlignment: maxLines > 1
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          if (icon != null)
            Padding(
              padding: EdgeInsets.only(
                left: 14,
                top: maxLines > 1 ? 14 : 0,
              ),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: kPrimaryYellow.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: kPrimaryYellow,
                ),
              ),
            ),
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: maxLines,
              style: TextStyle(
                fontSize: bold ? 15 : 14,
                fontWeight: bold
                    ? FontWeight.w600
                    : FontWeight.normal,
                color: kTextDark,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(
                  color: kTextGrey,
                  fontSize: 14,
                  fontWeight: FontWeight.normal,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Options card ----------

  Widget _buildOptionsCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: _softShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: Column(
            children: [
              _buildOptionRow(
                icon: Icons.calendar_today_outlined,
                label: 'Date',
                value: _formattedDate,
                onTap: _pickDate,
              ),
              _divider(),
              _buildOptionRow(
                icon: Icons.access_time,
                label: 'Time',
                value: _formattedTime,
                onTap: _pickTime,
              ),
              _divider(),
              _buildOptionRow(
                icon: Icons.flag_outlined,
                label: 'Priority',
                value: _priority,
                onTap: _pickPriority,
                accent: _priorityColor(_priority),
                showDot: true,
              ),
              _divider(),
              _buildOptionRow(
                icon: Icons.folder_outlined,
                label: 'Category',
                value: _category,
                onTap: _pickCategory,
              ),
              _divider(),
              _buildReminderRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() => Divider(
    height: 1,
    thickness: 1,
    indent: 66,
    color: AppColors.divider,
  );

  Widget _iconChip(
      IconData icon,
      Color color,
      ) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(
        icon,
        size: 19,
        color: color,
      ),
    );
  }

  Widget _buildOptionRow({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
    Color accent = kPrimaryYellow,
    bool showDot = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        child: Row(
          children: [
            _iconChip(icon, accent),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: kTextDark,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: showDot
                    ? accent.withOpacity(0.12)
                    : kBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showDot) ...[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: showDot ? accent : kTextDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: kTextGrey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 10,
      ),
      child: Row(
        children: [
          _iconChip(
            Icons.notifications_none,
            kPrimaryYellow,
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'Reminder',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: kTextDark,
              ),
            ),
          ),
          Switch(
            value: _reminderOn,
            activeColor: AppColors.surface,
            activeTrackColor: kPrimaryYellow,
            onChanged: (val) {
              setState(() => _reminderOn = val);
            },
          ),
        ],
      ),
    );
  }

  // ---------- Add Task button ----------

  Widget _buildAddButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: _saving
            ? []
            : [
          BoxShadow(
            color: kPrimaryYellow.withOpacity(0.4),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _saving ? null : _handleAddTask,
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimaryYellow,
          foregroundColor: AppColors.buttonText,
          disabledBackgroundColor: AppColors.buttonDisabled,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          elevation: 0,
        ),
        child: _saving
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.buttonText,
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(
              Icons.add_task_rounded,
              size: 20,
              color: AppColors.buttonText,
            ),
            SizedBox(width: 8),
            Text(
              'Add Task',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.buttonText,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Notification permission ----------

  Future<bool> _askNotificationPermission() async {
    final prefs = await SharedPreferences.getInstance();

    final alreadyAsked =
        prefs.getBool("notification_permission_asked") ?? false;

    if (alreadyAsked) {
      return await NotificationService.instance.hasPermission();
    }

    if (!mounted) return false;

    final allow = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text("Enable Reminders"),
          content: const Text(
            "Planify uses notifications to remind you about your upcoming tasks.",
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, false),
              child: const Text(
                "Not Now",
                style: TextStyle(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.buttonText,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () =>
                  Navigator.pop(context, true),
              child: const Text("Allow"),
            ),
          ],
        );
      },
    ) ??
        false;

    if (!allow) {
      return false;
    }

    await prefs.setBool(
      "notification_permission_asked",
      true,
    );

    return await NotificationService.instance
        .requestPermission();
  }
}
