import 'dart:io';

import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';
import 'package:planify/screens/add_task_screen/add_task_screen.dart';
import 'package:planify/screens/calendar/calender_screen.dart';
import 'package:planify/screens/all_tasks/all_tasks_screen.dart';
import 'package:planify/database_helper/DatabaseHelper.dart';
import 'package:planify/models/Task.dart';
import 'package:planify/screens/category/categories_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:planify/screens/profile/profile_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:planify/screens/statstics/statistics_screen.dart';
import 'package:planify/screens/notification/notifications_screen.dart';
import 'package:planify/screens/about_us/about_us_screen.dart';
import 'package:planify/screens/notes_screen/notes_screen.dart';
import 'package:planify/widgets/bottom_nav_bar.dart';

// Planify yellow theme
const Color kPrimaryPurple = AppColors.primary;
const Color kDarkPurple = AppColors.primaryDark;
const Color kBg = AppColors.background;
const Color kTextDark = AppColors.textPrimary;
const Color kTextGrey = AppColors.textSecondary;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey =
  GlobalKey<ScaffoldState>();

  final GlobalKey<ProfileScreenState> _profileKey =
  GlobalKey<ProfileScreenState>();

  // Refresh the persisted calendar tab when it is tapped.
  final GlobalKey<CalendarTaskScreenState> _calendarKey =
  GlobalKey<CalendarTaskScreenState>();

  List<Task> _todayTasks = [];
  int _todayTotalCount = 0;
  bool _loading = true;

  bool _hasUnreadNotifications = false;
  File? _profileImage;
  final ImagePicker _picker = ImagePicker();

  String userName = '';
  String? profileImagePath;

  int _selectedIndex = 0;

  static const double _maxBodyWidth = 750;

  late final AnimationController _entryController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();

    loadUserName();
    loadProfileImage();
    _loadTodayTasks();
    _checkUnreadNotifications();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _entryController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkUnreadNotifications();
      loadProfileImage();
      loadUserName();
    }
  }

  Future<void> _checkUnreadNotifications() async {
    final count =
    await DatabaseHelper.instance.getUnreadNotificationCount();

    if (!mounted) return;

    setState(() {
      _hasUnreadNotifications = count > 0;
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _loadTodayTasks() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    final all = await DatabaseHelper.instance.getAllTasks();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final todays = all
        .where((t) => _isSameDay(t.date, today))
        .toList()
      ..sort((a, b) {
        final aMin = a.time.hour * 60 + a.time.minute;
        final bMin = b.time.hour * 60 + b.time.minute;
        return aMin.compareTo(bMin);
      });

    if (!mounted) return;

    setState(() {
      _todayTotalCount = todays.length;
      _todayTasks = todays.take(5).toList();
      _loading = false;
    });
  }

  Future<void> _toggleDone(Task task) async {
    await DatabaseHelper.instance.toggleTaskDone(
      task,
      !task.isDone,
    );
    _loadTodayTasks();
  }

  Future<void> _deleteTask(Task task) async {
    if (task.id == null) return;

    await DatabaseHelper.instance.deleteTask(task.id!);
    _loadTodayTasks();
  }

  Future<void> _showDeleteDialog(Task task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Delete Task',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          "Are you sure you want to delete '${task.title}'?",
          style: const TextStyle(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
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

  Future<void> _showEditDialog(Task task) async {
    final titleController = TextEditingController(text: task.title);
    final descController =
    TextEditingController(text: task.description);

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
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: options
                .map(
                  (o) => ListTile(
                title: Text(
                  o,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                  ),
                ),
                trailing: o == selected
                    ? const Icon(
                  Icons.check,
                  color: AppColors.primaryDark,
                )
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
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Edit Task',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: titleController,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          labelStyle: TextStyle(
                            color: AppColors.textSecondary,
                          ),
                          focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descController,
                        maxLines: 2,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          labelStyle: TextStyle(
                            color: AppColors.textSecondary,
                          ),
                          focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => pickOption(
                          sheetContext: context,
                          options: const [
                            'Work',
                            'Personal',
                            'Study',
                            'Health',
                          ],
                          selected: category,
                          onPicked: (val) =>
                              setDialogState(() => category = val),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: AppColors.border,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.folder_outlined,
                                size: 18,
                                color: AppColors.primaryDark,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Category',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                category,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => pickOption(
                          sheetContext: context,
                          options: const ['Low', 'Medium', 'High'],
                          selected: priority,
                          onPicked: (val) =>
                              setDialogState(() => priority = val),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: AppColors.border,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.flag_outlined,
                                size: 18,
                                color: AppColors.primaryDark,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Priority',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                priority,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(
                                Icons.calendar_today,
                                size: 16,
                              ),
                              label: Text(
                                '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: const BorderSide(
                                  color: AppColors.border,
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
                                        colorScheme:
                                        const ColorScheme.light(
                                          primary: AppColors.primaryDark,
                                          onPrimary: Colors.white,
                                          surface: AppColors.surface,
                                          onSurface:
                                          AppColors.textPrimary,
                                        ),
                                      ),
                                      child: child!,
                                    );
                                  },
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
                              icon: const Icon(
                                Icons.access_time,
                                size: 16,
                              ),
                              label: Text(
                                selectedTime.format(context),
                                style: const TextStyle(fontSize: 12),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              onPressed: () async {
                                final picked = await showTimePicker(
                                  context: context,
                                  initialTime: selectedTime,
                                  builder: (context, child) {
                                    return Theme(
                                      data: Theme.of(context).copyWith(
                                        colorScheme:
                                        const ColorScheme.light(
                                          primary: AppColors.primaryDark,
                                          onPrimary: Colors.white,
                                          surface: AppColors.surface,
                                          onSurface:
                                          AppColors.textPrimary,
                                        ),
                                      ),
                                      child: child!,
                                    );
                                  },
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
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, false),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.buttonPrimary,
                    foregroundColor: AppColors.buttonText,
                    elevation: 0,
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

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext, true);
                    }
                  },
                  child: const Text(
                    'Save',
                    style: TextStyle(fontWeight: FontWeight.bold),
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

    if (result == true) _loadTodayTasks();
  }

  int get completedCount =>
      _todayTasks.where((t) => t.isDone).length;

  // Fade + slide reveal within a part of the entry animation
  Widget _reveal({
    required double begin,
    required double end,
    required Widget child,
    Offset offset = const Offset(0, 0.12),
  }) {
    final curved = _entryController.drive(
      CurveTween(
        curve: Interval(begin, end, curve: Curves.easeOutCubic),
      ),
    );

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: curved.drive(
          Tween<Offset>(begin: offset, end: Offset.zero),
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _buildHomeTab(context),
      CalendarTaskScreen(
        key: _calendarKey,
        showFab: false,
      ),
      const NotesScreen(),
      const StatisticsScreen(),
      ProfileScreen(
        key: _profileKey,
        onProfileUpdated: () {
          loadProfileImage();
          loadUserName();
        },
      ),
    ];

    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildDrawer(context),
      backgroundColor: kBg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: _maxBodyWidth,
            ),
            child: IndexedStack(
              index: _selectedIndex,
              children: tabs,
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        selectedIndex: _selectedIndex,
        onTabSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });

          switch (index) {
            case 0:
              _loadTodayTasks();
              loadProfileImage();
              loadUserName();
              break;

            case 1:
              _calendarKey.currentState?.refreshToToday();
              break;

            case 2:
              break;

            case 3:
              loadProfileImage();
              loadUserName();
              break;

            case 4:
              _profileKey.currentState?.reload();
              break;
          }
        },
      ),
    );
  }

  // ---------- Decorative background pieces ----------
  Widget _softCircle(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surfaceYellow.withOpacity(opacity),
      ),
    );
  }

  Widget _accentDot(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary.withOpacity(opacity),
      ),
    );
  }

  // ---------- Tasks (Home) tab ----------
  Widget _buildHomeTab(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    final horizontalPadding =
    (screenWidth * 0.04).clamp(14.0, 24.0).toDouble();

    final taskListHeight =
    (screenHeight * 0.35).clamp(200.0, 480.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Soft background gradient
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.background,
                  AppColors.surfaceYellow.withOpacity(0.45),
                ],
              ),
            ),
          ),
        ),

        // Soft decorative circles
        Positioned(
          top: -screenHeight * 0.06,
          right: -screenWidth * 0.18,
          child: _softCircle(
            (screenWidth * 0.5).clamp(160.0, 280.0),
            0.35,
          ),
        ),
        Positioned(
          bottom: -screenHeight * 0.05,
          left: -screenWidth * 0.2,
          child: _softCircle(
            (screenWidth * 0.55).clamp(180.0, 300.0),
            0.28,
          ),
        ),

        // Small accent dots
        Positioned(
          top: screenHeight * 0.30,
          right: screenWidth * 0.04,
          child: _accentDot(10, 0.35),
        ),
        Positioned(
          top: screenHeight * 0.55,
          left: screenWidth * 0.03,
          child: _accentDot(12, 0.25),
        ),

        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 12,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _reveal(
                  begin: 0.0,
                  end: 0.3,
                  offset: const Offset(0, -0.3),
                  child: _buildTopBar(),
                ),
                const SizedBox(height: 20),
                _reveal(
                  begin: 0.08,
                  end: 0.4,
                  child: _buildGreeting(),
                ),
                const SizedBox(height: 20),
                _reveal(
                  begin: 0.2,
                  end: 0.55,
                  offset: const Offset(0, 0.18),
                  child: _buildProgressCard(),
                ),
                const SizedBox(height: 24),
                _reveal(
                  begin: 0.4,
                  end: 0.7,
                  child: _buildSectionTitle('Quick Actions'),
                ),
                const SizedBox(height: 12),
                _reveal(
                  begin: 0.45,
                  end: 0.78,
                  child: _buildQuickActions(context),
                ),
                const SizedBox(height: 24),
                _reveal(
                  begin: 0.58,
                  end: 0.88,
                  child: _buildSectionTitle(
                    "Today's Tasks",
                    onSeeAll: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AllTasksScreen(),
                        ),
                      );
                      _loadTodayTasks();
                    },
                  ),
                ),
                const SizedBox(height: 8),
                _reveal(
                  begin: 0.65,
                  end: 1.0,
                  child: SizedBox(
                    height: taskListHeight,
                    child: _loading
                        ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                        : _todayTasks.isEmpty
                        ? _buildEmptyToday()
                        : ListView.builder(
                      padding:
                      const EdgeInsets.only(bottom: 80),
                      itemCount: _todayTasks.length,
                      itemBuilder: (context, index) =>
                          _buildTaskTile(
                            context,
                            _todayTasks[index],
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ---------- Top bar ----------
  Widget _topIconButton({
    required Widget child,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surface,
      elevation: 3,
      shadowColor: AppColors.shadow,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Center(child: child),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _topIconButton(
          onTap: () {
            _scaffoldKey.currentState?.openDrawer();
          },
          child: const Icon(
            Icons.menu,
            color: AppColors.textPrimary,
            size: 24,
          ),
        ),
        Row(
          children: [
            _topIconButton(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                );
                _checkUnreadNotifications();
              },
              child: Stack(
                children: [
                  const Icon(
                    Icons.notifications_none,
                    color: AppColors.textPrimary,
                    size: 24,
                  ),
                  if (_hasUnreadNotifications)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.surface,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary,
                    AppColors.primaryDark,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.surfaceYellow,
                backgroundImage: _profileImage != null
                    ? FileImage(_profileImage!)
                    : null,
                child: _profileImage == null
                    ? const Icon(
                  Icons.person,
                  color: AppColors.primaryDark,
                  size: 20,
                )
                    : null,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------- Greeting ----------
  Widget _buildGreeting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text:
                'Hello${userName.isNotEmpty ? ', $userName' : ''}! ',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const TextSpan(
                text: '👋',
                style: TextStyle(fontSize: 22),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface.withOpacity(0.7),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.borderYellow.withOpacity(0.7),
            ),
          ),
          child: const Text(
            "What's on your plan for today?",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  // ---------- Progress card ----------
  Widget _buildProgressCard() {
    final total = _todayTotalCount;
    final done = _todayTasks.where((t) => t.isDone).length;
    final progress = total == 0 ? 0.0 : done / total;
    final percent = (progress * 100).round();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [
            AppColors.gradientStart,
            AppColors.gradientMiddle,
            AppColors.gradientEnd,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: AppColors.primary.withOpacity(0.25),
            blurRadius: 24,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative circles inside the card
          Positioned(
            top: -40,
            right: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.16),
              ),
            ),
          ),
          Positioned(
            bottom: -45,
            left: -25,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Today's Progress",
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$done / $total Tasks',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: value,
                              minHeight: 8,
                              backgroundColor:
                              Colors.white.withOpacity(0.65),
                              valueColor:
                              const AlwaysStoppedAnimation<Color>(
                                AppColors.textPrimary,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$percent% Completed',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.35),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.4),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: progress),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) {
                            return CircularProgressIndicator(
                              value: value,
                              strokeWidth: 5,
                              strokeCap: StrokeCap.round,
                              backgroundColor:
                              Colors.white.withOpacity(0.65),
                              valueColor:
                              const AlwaysStoppedAnimation<Color>(
                                AppColors.textPrimary,
                              ),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$percent%',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Section header ----------
  Widget _buildSectionTitle(
      String title, {
        VoidCallback? onSeeAll,
      }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceYellow.withOpacity(0.8),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.borderYellow.withOpacity(0.7),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'All Tasks',
                    style: TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 11,
                    color: AppColors.primaryDark,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ---------- Quick actions ----------
  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      {
        'icon': Icons.add,
        'label': 'Add Task',
        'filled': true,
      },
      {
        'icon': Icons.calendar_today_outlined,
        'label': 'Calendar',
        'filled': false,
      },
      {
        'icon': Icons.folder_outlined,
        'label': 'Categories',
        'filled': false,
      },
      {
        'icon': Icons.list_alt,
        'label': 'All Tasks',
        'filled': false,
      },
    ];

    return Row(
      children: actions.map((a) {
        final isFilled = a['filled'] as bool;

        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            child: Material(
              color: AppColors.surface,
              elevation: 4,
              shadowColor: AppColors.shadow,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                splashColor: AppColors.surfaceYellow,
                highlightColor:
                AppColors.surfaceYellow.withOpacity(0.5),
                onTap: () async {
                  if (a['label'] == 'Add Task') {
                    final added = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AddTaskScreen(),
                      ),
                    );

                    if (added == true) {
                      _loadTodayTasks();
                    }
                  } else if (a['label'] == 'Calendar') {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                        const CalendarTaskScreen(showFab: true),
                      ),
                    );
                    _loadTodayTasks();
                  } else if (a['label'] == 'Categories') {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CategoriesScreen(),
                      ),
                    );
                    _loadTodayTasks();
                  } else if (a['label'] == 'All Tasks') {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AllTasksScreen(),
                      ),
                    );
                    _loadTodayTasks();
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isFilled
                              ? AppColors.primary
                              : AppColors.surfaceYellow,
                          shape: BoxShape.circle,
                          border: isFilled
                              ? null
                              : Border.all(
                            color: AppColors.borderYellow
                                .withOpacity(0.8),
                          ),
                          boxShadow: isFilled
                              ? [
                            BoxShadow(
                              color: AppColors.primary
                                  .withOpacity(0.5),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                              : null,
                        ),
                        child: Icon(
                          a['icon'] as IconData,
                          size: 20,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          a['label'] as String,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ---------- Empty state ----------
  Widget _buildEmptyToday() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceYellow.withOpacity(0.7),
              border: Border.all(
                color: AppColors.borderYellow.withOpacity(0.6),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.surfaceYellow.withOpacity(0.8),
                  blurRadius: 24,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Icon(
              Icons.task_alt,
              size: 42,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'No tasks added for today yet',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Task tile ----------
  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return AppColors.error;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return AppColors.primaryDark;
    }
  }

  Widget _tinyChip(String label, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskTile(BuildContext context, Task task) {
    final accent = task.isDone
        ? AppColors.textLight
        : _priorityColor(task.priority);

    return Dismissible(
      key: ValueKey(task.id ?? task.title),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _deleteTask(task),
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(0.12),
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(
          Icons.delete_outline,
          color: AppColors.error,
        ),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) {
          return Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 14 * (1 - value)),
              child: child,
            ),
          );
        },
        child: GestureDetector(
          onLongPress: () => _showDeleteDialog(task),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.border,
                width: 0.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Priority accent strip
                  Container(
                    width: 5,
                    color: accent,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => _toggleDone(task),
                            child: AnimatedContainer(
                              duration:
                              const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: task.isDone
                                    ? AppColors.primary
                                    : AppColors.surface,
                                border: Border.all(
                                  color: task.isDone
                                      ? AppColors.primaryDark
                                      : AppColors.border,
                                  width: 2,
                                ),
                                boxShadow: task.isDone
                                    ? [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withOpacity(0.45),
                                    blurRadius: 8,
                                  ),
                                ]
                                    : null,
                              ),
                              child: task.isDone
                                  ? const Icon(
                                Icons.check,
                                size: 16,
                                color: AppColors.buttonText,
                              )
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.title,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: task.isDone
                                        ? AppColors.textLight
                                        : AppColors.textPrimary,
                                    decoration: task.isDone
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                ),
                                if (task.description.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    task.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                                if (task.category.isNotEmpty ||
                                    task.priority.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      if (task.category.isNotEmpty)
                                        _tinyChip(
                                          task.category,
                                          AppColors.primaryDark,
                                          icon: Icons.folder_outlined,
                                        ),
                                      if (task.priority.isNotEmpty)
                                        _tinyChip(
                                          task.priority,
                                          accent,
                                          icon: Icons.flag_outlined,
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            mainAxisAlignment:
                            MainAxisAlignment.center,
                            crossAxisAlignment:
                            CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceYellow
                                      .withOpacity(0.8),
                                  borderRadius:
                                  BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.access_time,
                                      size: 11,
                                      color: AppColors.primaryDark,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      task.time.format(context),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color:
                                        AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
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
                                        size: 17,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  GestureDetector(
                                    onTap: () => _showEditDialog(task),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.edit_outlined,
                                        size: 17,
                                        color:
                                        AppColors.textSecondary,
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> loadUserName() async {
    final name = await DatabaseHelper.instance.getUserName();

    if (!mounted) return;

    setState(() {
      userName = name ?? '';
    });
  }

  Future<void> loadProfileImage() async {
    final path = await DatabaseHelper.instance.getProfileImage();

    if (!mounted) return;

    setState(() {
      profileImagePath = path;

      if (path != null && path.isNotEmpty) {
        _profileImage = File(path);
      } else {
        _profileImage = null;
      }
    });
  }

  // ---------- Edit name from Drawer ----------

  Future<void> _editNameFromDrawer() async {
    final controller = TextEditingController(text: userName);

    try {
      final result = await showDialog<String>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Edit Name',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: TextField(
              controller: controller,
              autofocus: false,
              textInputAction: TextInputAction.done,
              style: const TextStyle(
                color: AppColors.textPrimary,
              ),
              decoration: const InputDecoration(
                hintText: 'Enter your name',
                hintStyle: TextStyle(
                  color: AppColors.textLight,
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              onSubmitted: (_) {
                FocusScope.of(dialogContext).unfocus();

                Navigator.of(dialogContext).pop(
                  controller.text.trim(),
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () {
                  FocusScope.of(dialogContext).unfocus();
                  Navigator.of(dialogContext).pop();
                },
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.buttonPrimary,
                  foregroundColor: AppColors.buttonText,
                  elevation: 0,
                ),
                onPressed: () {
                  FocusScope.of(dialogContext).unfocus();

                  Navigator.of(dialogContext).pop(
                    controller.text.trim(),
                  );
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      if (result != null && result.isNotEmpty) {
        await DatabaseHelper.instance.saveUserName(result);

        if (!mounted) return;

        setState(() {
          userName = result;
        });

        _profileKey.currentState?.reload();
      }
    } finally {
      // Allow the dialog's closing transition to finish
      // before disposing its TextField controller.
      await Future<void>.delayed(
        const Duration(milliseconds: 350),
      );

      controller.dispose();
    }
  }


  // ---------- Choose Camera or Gallery ----------
  Future<void> _showImageSourcePicker() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choose Profile Photo',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt,
                  color: AppColors.primaryDark,
                ),
                title: const Text(
                  'Take Photo with Camera',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                  ),
                ),
                onTap: () =>
                    Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library,
                  color: AppColors.primaryDark,
                ),
                title: const Text(
                  'Choose from Gallery',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                  ),
                ),
                onTap: () =>
                    Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source != null) {
      _pickImage(source);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? image = await _picker.pickImage(
      source: source,
    );

    if (image == null) return;

    final appDir = await getApplicationDocumentsDirectory();
    final fileName = p.basename(image.path);

    final savedImage = await File(image.path).copy(
      '${appDir.path}/$fileName',
    );

    await DatabaseHelper.instance.saveProfileImage(savedImage.path);

    if (!mounted) return;

    setState(() {
      _profileImage = savedImage;
      profileImagePath = savedImage.path;
    });

    // Instantly refresh ProfileScreen if active.
    _profileKey.currentState?.reload();
  }

  // ---------- Drawer ----------
  Widget _drawerTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: AppColors.surface.withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          splashColor: AppColors.surfaceYellow,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceYellow,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.borderYellow.withOpacity(0.8),
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 19,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    final drawerWidth =
    (MediaQuery.of(context).size.width * 0.8).clamp(260.0, 320.0);

    return Drawer(
      width: drawerWidth,
      backgroundColor: AppColors.surfaceYellow,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.surfaceYellow,
              AppColors.background,
            ],
          ),
        ),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 30,
                bottom: 30,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.surfaceYellow,
                    AppColors.primary.withOpacity(0.45),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: -50,
                    right: -40,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.25),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -40,
                    left: -30,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.18),
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      GestureDetector(
                        onTap: _showImageSourcePicker,
                        child: Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.surface,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withOpacity(0.45),
                                    blurRadius: 18,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 35,
                                backgroundColor:
                                AppColors.surfaceYellow,
                                backgroundImage: _profileImage != null
                                    ? FileImage(_profileImage!)
                                    : null,
                                child: _profileImage == null
                                    ? const Icon(
                                  Icons.person,
                                  size: 35,
                                  color: AppColors.primaryDark,
                                )
                                    : null,
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.primary,
                                  border: Border.all(
                                    color: AppColors.surface,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 13,
                                  color: AppColors.buttonText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: _editNameFromDrawer,
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  userName.isNotEmpty
                                      ? userName
                                      : 'User',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.edit,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _drawerTile(
                    icon: Icons.category,
                    title: 'Categories',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                          const CategoriesScreen(),
                        ),
                      );
                    },
                  ),
                  _drawerTile(
                    icon: Icons.settings,
                    title: 'Settings',
                    onTap: () {
                      Navigator.pop(context);
                      setState(() {
                        _selectedIndex = 4;
                      });
                      _profileKey.currentState?.reload();
                    },
                  ),
                  _drawerTile(
                    icon: Icons.info_outline,
                    title: 'About',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                          const AboutUsScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}