import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';
import 'package:planify/database_helper/DatabaseHelper.dart';
import 'package:planify/models/Task.dart';
import 'package:planify/screens/add_task_screen/add_task_screen.dart';
import 'package:planify/screens/all_tasks/all_tasks_screen.dart';

class CalendarTaskScreen extends StatefulWidget {
  final bool showFab;
  final VoidCallback? onBackTap;

  const CalendarTaskScreen({
    super.key,
    this.showFab = true,
    this.onBackTap,
  });

  @override
  State<CalendarTaskScreen> createState() => CalendarTaskScreenState();
}

class CalendarTaskScreenState extends State<CalendarTaskScreen> {
  static const Color yellow = AppColors.primary;
  static const Color bg = AppColors.background;

  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  List<Task> _allTasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _visibleMonth = DateTime(now.year, now.month, 1);
    _loadTasks();
  }

  /// Call this whenever the screen becomes visible again (e.g. bottom nav
  /// tap) so it jumps back to today and reloads tasks from the DB.
  void refreshToToday() {
    final now = DateTime.now();
    setState(() {
      _selectedDate = DateTime(now.year, now.month, now.day);
      _visibleMonth = DateTime(now.year, now.month, 1);
    });
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    final tasks = await DatabaseHelper.instance.getAllTasks();
    if (!mounted) return;
    setState(() {
      _allTasks = tasks;
      _loading = false;
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<Task> get _tasksForSelectedDate {
    final list =
    _allTasks.where((t) => _isSameDay(t.date, _selectedDate)).toList();
    list.sort((a, b) {
      final aMin = a.time.hour * 60 + a.time.minute;
      final bMin = b.time.hour * 60 + b.time.minute;
      return aMin.compareTo(bMin);
    });
    return list;
  }

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth =
          DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    });
  }

  Future<void> _openAddTaskScreen() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddTaskScreen(initialDate: _selectedDate),
      ),
    );
    if (result == true) {
      _loadTasks();
    }
  }

  Future<void> _toggleDone(Task task) async {
    final updated = task.copyWith(isDone: !task.isDone);
    await DatabaseHelper.instance.updateTask(updated);
    _loadTasks();
  }

  Future<void> _deleteTask(Task task) async {
    if (task.id == null) return;
    await DatabaseHelper.instance.deleteTask(task.id!);
    _loadTasks();
  }

  // Round icon button used in header / month selector
  Widget _roundIconButton({
    required IconData icon,
    required VoidCallback onPressed,
    double iconSize = 20,
  }) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.borderYellow.withOpacity(0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: iconSize, color: AppColors.primaryDark),
        onPressed: onPressed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isWideScreen = screenSize.width >= 650;
    final isSmallHeight = screenSize.height < 600;

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          // Soft background gradient
          Container(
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

          // Soft decorative circles
          Positioned(
            top: -screenSize.height * 0.06,
            right: -screenSize.width * 0.18,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceYellow.withOpacity(0.5),
              ),
            ),
          ),
          Positioned(
            bottom: -screenSize.height * 0.05,
            left: -screenSize.width * 0.2,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceYellow.withOpacity(0.35),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      // Fixed Header
                      _buildHeader(context),
                      const SizedBox(height: 14),

                      // Main Responsive Body
                      Expanded(
                        child: isSmallHeight
                        // Prevent overflow on short screens/landscape
                            ? SingleChildScrollView(
                          child: Column(
                            children: [
                              _buildMonthSelector(),
                              const SizedBox(height: 12),
                              _buildCalendarGrid(),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 300,
                                child: _loading
                                    ? const Center(
                                  child: CircularProgressIndicator(),
                                )
                                    : _buildTaskList(),
                              ),
                            ],
                          ),
                        )
                            : isWideScreen
                        // Side-by-side layout for tablets and desktop
                            ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: SingleChildScrollView(
                                child: Column(
                                  children: [
                                    _buildMonthSelector(),
                                    const SizedBox(height: 12),
                                    _buildCalendarGrid(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 6,
                              child: _loading
                                  ? const Center(
                                child:
                                CircularProgressIndicator(),
                              )
                                  : _buildTaskList(),
                            ),
                          ],
                        )
                        // Vertical layout for phones
                            : Column(
                          children: [
                            _buildMonthSelector(),
                            const SizedBox(height: 12),
                            _buildCalendarGrid(),
                            const SizedBox(height: 16),
                            Expanded(
                              child: _loading
                                  ? const Center(
                                child:
                                CircularProgressIndicator(),
                              )
                                  : _buildTaskList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: widget.showFab
          ? Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: yellow.withOpacity(0.5),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton(
          backgroundColor: yellow,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          onPressed: _openAddTaskScreen,
          child: const Icon(
            Icons.add,
            color: AppColors.buttonText,
          ),
        ),
      )
          : null,
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          "Calendar",
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.textPrimary,
            letterSpacing: 0.3,
          ),
        ),
        _roundIconButton(
          icon: Icons.list_alt,
          iconSize: 22,
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AllTasksScreen(),
              ),
            );
            _loadTasks();
          },
        ),
      ],
    );
  }

  Widget _buildMonthSelector() {
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            AppColors.surface,
            AppColors.surfaceYellow.withOpacity(0.6),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.borderYellow.withOpacity(0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _roundIconButton(
            icon: Icons.chevron_left,
            iconSize: 22,
            onPressed: () => _changeMonth(-1),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                size: 18,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 8),
              Text(
                '${monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          _roundIconButton(
            icon: Icons.chevron_right,
            iconSize: 22,
            onPressed: () => _changeMonth(1),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final firstDayOfMonth =
    DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final startOffset = firstDayOfMonth.weekday % 7;

    final leadingPrevMonthDays = startOffset;
    final totalCells =
        ((leadingPrevMonthDays + daysInMonth) / 7).ceil() * 7;

    final prevMonth =
    DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1);
    final prevMonthDays =
        DateTime(_visibleMonth.year, _visibleMonth.month, 0).day;

    List<DateTime> cellDates = [];
    for (int i = 0; i < totalCells; i++) {
      final dayNum = i - leadingPrevMonthDays + 1;
      if (dayNum < 1) {
        cellDates.add(
          DateTime(prevMonth.year, prevMonth.month, prevMonthDays + dayNum),
        );
      } else if (dayNum > daysInMonth) {
        cellDates.add(
          DateTime(
            _visibleMonth.year,
            _visibleMonth.month + 1,
            dayNum - daysInMonth,
          ),
        );
      } else {
        cellDates.add(
          DateTime(_visibleMonth.year, _visibleMonth.month, dayNum),
        );
      }
    }

    final daysWithTasks = _allTasks.map((t) => t.date).toSet();

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surface,
            AppColors.surfaceYellow.withOpacity(0.4),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.borderYellow.withOpacity(0.7),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Weekday Labels
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceYellow.withOpacity(0.55),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: const ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT']
                  .map(
                    (d) => Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              )
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),

          // Calendar Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cellDates.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 2,
              childAspectRatio: 1.1,
            ),
            itemBuilder: (context, index) {
              final date = cellDates[index];
              final inCurrentMonth = date.month == _visibleMonth.month;
              final isSelected = _isSameDay(date, _selectedDate);
              final now = DateTime.now();
              final isToday =
              _isSameDay(date, DateTime(now.year, now.month, now.day));
              final hasTasks =
              daysWithTasks.any((d) => _isSameDay(d, date));

              return GestureDetector(
                onTap: () => setState(() => _selectedDate = date),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          // Scale day circle according to cell width
                          final dynamicSize =
                          (constraints.maxWidth * 0.7).clamp(24.0, 34.0);

                          return Container(
                            width: dynamicSize,
                            height: dynamicSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: isSelected
                                  ? const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.primary,
                                  AppColors.primaryDark,
                                ],
                              )
                                  : null,
                              color: isSelected
                                  ? null
                                  : isToday
                                  ? AppColors.surfaceYellow
                                  : Colors.transparent,
                              border: isToday && !isSelected
                                  ? Border.all(color: yellow, width: 1.4)
                                  : null,
                              boxShadow: isSelected
                                  ? [
                                BoxShadow(
                                  color: yellow.withOpacity(0.55),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                                  : null,
                            ),
                            child: Center(
                              child: Text(
                                '${date.day}',
                                style: TextStyle(
                                  fontSize: dynamicSize * 0.42,
                                  color: isSelected
                                      ? AppColors.buttonText
                                      : inCurrentMonth
                                      ? AppColors.textPrimary
                                      : AppColors.textLight,
                                  fontWeight: isSelected || isToday
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 2),
                      if (hasTasks && !isSelected)
                        Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryDark,
                            shape: BoxShape.circle,
                          ),
                        )
                      else
                        const SizedBox(height: 5),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList() {
    final tasks = _tasksForSelectedDate;
    final now = DateTime.now();
    final isToday =
    _isSameDay(_selectedDate, DateTime(now.year, now.month, now.day));
    final label = isToday
        ? 'Tasks Today'
        : 'Tasks on ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surface,
            AppColors.surfaceYellow.withOpacity(0.3),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.borderYellow.withOpacity(0.7),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceYellow,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.event_note_rounded,
                  size: 18,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceYellow,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.borderYellow.withOpacity(0.8),
                  ),
                ),
                child: Text(
                  '${tasks.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: tasks.isEmpty
                ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceYellow.withOpacity(0.8),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      size: 32,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No tasks for this day',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
                : ListView.separated(
              itemCount: tasks.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final task = tasks[index];
                return Dismissible(
                  key: ValueKey(task.id ?? task.title + index.toString()),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => _deleteTask(task),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: task.isDone
                          ? AppColors.surface
                          : AppColors.surfaceYellow.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.borderYellow.withOpacity(0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => _toggleDone(task),
                          child: Icon(
                            task.isDone
                                ? Icons.check_circle
                                : Icons.circle,
                            color: task.isDone
                                ? AppColors.success
                                : yellow,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            task.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              decoration: task.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: task.isDone
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color:
                              AppColors.borderYellow.withOpacity(0.7),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 12,
                                color: AppColors.primaryDark,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                task.time.format(context),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}