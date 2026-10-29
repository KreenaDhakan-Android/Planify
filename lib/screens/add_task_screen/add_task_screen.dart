
import 'package:flutter/material.dart';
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _pickPriority() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _buildOptionSheet(['Low', 'Medium', 'High'], _priority),
    );
    if (picked != null) setState(() => _priority = picked);
  }

  // ── Category picking — now reads from the DB (defaults + custom) ──
  Future<void> _pickCategory() async {
    final categories = await DatabaseHelper.instance.getAllCategories();
    final names = categories.map((c) => c.name).toList();

    if (!mounted) return;

    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...names.map(
                  (o) => ListTile(
                title: Text(o),
                trailing: o == _category
                    ? const Icon(Icons.check, color: kPrimaryYellow)
                    : null,
                onTap: () => Navigator.pop(context, o),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(
                Icons.add_circle_outline,
                color: kPrimaryYellow,
              ),
              title: const Text(
                'New Category',
                style: TextStyle(
                  color: kPrimaryYellow,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => Navigator.pop(context, _kAddNewCategorySentinel),
            ),
          ],
        ),
      ),
    );

    if (picked == null) return;

    if (picked == _kAddNewCategorySentinel) {
      final newName = await _showAddCategoryDialog();
      if (newName != null && newName.isNotEmpty) {
        setState(() => _category = newName);
      }
      return;
    }

    setState(() => _category = picked);
  }

  // Small inline dialog so the user never has to leave the add-task flow
  // to create a category. Saves it to the DB immediately, so it's
  // available everywhere (Categories screen, future tasks) right away.
  Future<String?> _showAddCategoryDialog() async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          title: const Text('New Category'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'e.g. Fitness, Finance, Travel',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryYellow,
                foregroundColor: AppColors.buttonText,
              ),
              onPressed: () async {
                final trimmed = controller.text.trim();

                if (trimmed.isEmpty) return;

                final exists =
                await DatabaseHelper.instance.categoryExists(trimmed);

                if (exists) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('That category already exists')),
                    );
                  }
                  return;
                }

                await DatabaseHelper.instance.insertCategory(trimmed);

                if (context.mounted) Navigator.pop(context, trimmed);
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

  Widget _buildOptionSheet(List<String> options, String selected) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: options
            .map(
              (o) => ListTile(
            title: Text(o),
            trailing: o == selected
                ? const Icon(Icons.check, color: kPrimaryYellow)
                : null,
            onTap: () => Navigator.pop(context, o),
          ),
        )
            .toList(),
      ),
    );
  }

  String get _formattedDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${_date.day} ${months[_date.month - 1]} ${_date.year}';
  }

  String get _formattedTime => _time.format(context);

  // ── Save to SQLite ───────────────────────────────────────────
  Future<void> _handleAddTask() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a task title')),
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
      final int taskId = await DatabaseHelper.instance.insertTask(task);

      if (_reminderOn) {
        bool granted = await NotificationService.instance.hasPermission();

        if (!granted) {
          granted = await _askNotificationPermission();
        }

        if (granted) {
          await NotificationService.instance.scheduleTaskNotification(
            notificationId: taskId,
            title: task.title,
            body: task.description.isEmpty
                ? "It's time for your task."
                : task.description,
            date: task.date,
            time: task.time,
          );
        }
      }

      if (!mounted) return;
      // Pop with `true` so the calling screen knows to refresh its list.
      Navigator.pop(context, true);
    } catch (e, stackTrace) {
      debugPrint("ERROR: $e");
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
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
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _titleController,
                    hint: 'Task title',
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _descController,
                    hint: 'Task description (optional)',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  _buildOptionsCard(),
                  const SizedBox(height: 28),
                  _buildAddButton(),
                  const SizedBox(height: 20),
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(
              Icons.close,
              color: kTextDark,
              size: 26,
            ),
          ),
          const Text(
            'Add New Task',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: kTextDark,
            ),
          ),
          GestureDetector(
            onTap: _saving ? null : _handleAddTask,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: kPrimaryYellow,
                shape: BoxShape.circle,
              ),
              child: _saving
                  ? const Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.buttonText,
                ),
              )
                  : const Icon(
                Icons.check,
                color: AppColors.buttonText,
                size: 18,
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
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(fontSize: 14, color: kTextDark),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            color: kTextGrey,
            fontSize: 14,
          ),
          border: InputBorder.none,
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  // ---------- Options card (Date, Time, Priority, Category, Reminder) ----------
  Widget _buildOptionsCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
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
    );
  }

  Widget _divider() => Divider(
    height: 1,
    thickness: 1,
    color: AppColors.divider,
  );

  Widget _buildOptionRow({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 20, color: kPrimaryYellow),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  color: kTextDark,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: kTextGrey,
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_none,
            size: 20,
            color: kPrimaryYellow,
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'Reminder',
              style: TextStyle(
                fontSize: 14,
                color: kTextDark,
              ),
            ),
          ),
          Switch(
            value: _reminderOn,
            activeColor: AppColors.surface,
            activeTrackColor: kPrimaryYellow,
            onChanged: (val) => setState(() => _reminderOn = val),
          ),
        ],
      ),
    );
  }

  // ---------- Add Task button ----------
  Widget _buildAddButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _saving ? null : _handleAddTask,
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimaryYellow,
          foregroundColor: AppColors.buttonText,
          disabledBackgroundColor: AppColors.buttonDisabled,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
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
            : const Text(
          'Add Task',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.buttonText,
          ),
        ),
      ),
    );
  }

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
          title: const Text("Enable Reminders"),
          content: const Text(
            "Planify uses notifications to remind you about your upcoming tasks.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                "Not Now",
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.buttonText,
              ),
              onPressed: () => Navigator.pop(context, true),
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

    await prefs.setBool("notification_permission_asked", true);

    return await NotificationService.instance.requestPermission();
  }
}
