import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';
import 'package:planify/models/statistics_helper.dart';

/// Planify — Statistics Screen
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  StatisticsData? statistics;
  bool isLoading = true;

  List<_DayData> _chartData = [];
  List<_CategoryData> _categories = [];
  int _selectedTab = 0;
  final List<String> _tabs = ['Overview', 'Daily', 'Weekly', 'Monthly'];

  static const double _maxContentWidth = 700;

  @override
  void initState() {
    super.initState();
    loadStatistics();
  }

  /// Load statistics based on the currently selected tab index
  Future<void> loadStatistics() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    final String selectedTimeframe = _tabs[_selectedTab];

    statistics = await StatisticsHelper.getStatistics(
      timeframe: selectedTimeframe.toLowerCase(),
    );

    if (!mounted || statistics == null) return;

    _chartData = statistics!.weeklyData.entries
        .map((e) => _DayData(e.key, e.value))
        .toList();

    // Yellow theme with distinct supporting category colors.
    final colors = [
      AppColors.primaryDark,
      const Color(0xFF4CD97B),
      const Color(0xFF3B82F6),
      const Color(0xFFFF8A3D),
      const Color(0xFFE05252),
      const Color(0xFF14B8A6),
      const Color(0xFF8B5CF6),
      const Color(0xFFEC4899),
    ];

    int total = statistics!.totalTasks;
    int index = 0;

    _categories = statistics!.categoryData.entries.map((e) {
      final percent = total == 0 ? 0 : ((e.value / total) * 100).round();

      final item = _CategoryData(
        e.key,
        e.value,
        percent,
        colors[index % colors.length],
      );

      index++;
      return item;
    }).toList();

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  // ── Shared visual helpers ────────────────────────────────────
  BoxDecoration _cardDecoration({double radius = 24}) {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: AppColors.shadow.withOpacity(0.35),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  Widget _cardTitle(IconData icon, String title) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.18),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 18, color: AppColors.primaryDark),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _timeframePill() {
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 6, top: 5, bottom: 5),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _tabs[_selectedTab],
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.primaryDark,
            size: 18,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding =
    (screenWidth * 0.04).clamp(14.0, 24.0).toDouble();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryDark,
          onRefresh: loadStatistics,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints:
                    const BoxConstraints(maxWidth: _maxContentWidth),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        12,
                        horizontalPadding,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeader(),
                          const SizedBox(height: 22),
                          _buildTabSelector(screenWidth),
                          const SizedBox(height: 22),
                          if (isLoading)
                            const SizedBox(
                              height: 300,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            )
                          else ...[
                            _buildProgressCard(),
                            const SizedBox(height: 26),
                            _buildSummaryHeader(),
                            const SizedBox(height: 14),
                            _buildSummaryGrid(screenWidth),
                            const SizedBox(height: 26),
                            _buildTasksCompletedCard(),
                            const SizedBox(height: 20),
                            _buildCategoryCard(screenWidth),
                            const SizedBox(height: 28),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Statistics',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Track your productivity',
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderYellow, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.25),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Icon(
            Icons.insights_rounded,
            color: AppColors.primaryDark,
            size: 24,
          ),
        ),
      ],
    );
  }

  Widget _buildTabSelector(double screenWidth) {
    final isSmall = screenWidth < 360;

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.35),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final bool selected = _selectedTab == index;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                if (_selectedTab != index) {
                  setState(() {
                    _selectedTab = index;
                  });
                  loadStatistics();
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                padding: EdgeInsets.symmetric(vertical: isSmall ? 9 : 11),
                decoration: BoxDecoration(
                  color:
                  selected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: selected
                      ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.45),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                      : [],
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _tabs[index],
                    style: TextStyle(
                      fontSize: isSmall ? 12 : 13.5,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.buttonText
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildProgressCard() {
    final total = statistics!.totalTasks;
    final completed = statistics!.completedTasks;
    final progress = statistics!.progress;

    String statusText;

    if (total == 0) {
      statusText = 'No tasks recorded';
    } else if (progress >= 100) {
      statusText = 'All tasks completed! 🎉';
    } else {
      statusText = '$completed of $total tasks completed';
    }

    final double barValue = (progress / 100).clamp(0.0, 1.0).toDouble();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.gradientStart,
            AppColors.gradientMiddle,
            AppColors.gradientEnd,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withOpacity(0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Decorative background circles
            Positioned(
              right: -40,
              bottom: -50,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.12),
                ),
              ),
            ),
            Positioned(
              right: -10,
              top: -10,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.22),
                ),
                child: const Center(
                  child: Text('🏆', style: TextStyle(fontSize: 56)),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Progress',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${statistics!.progress.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 52,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tasks Completed',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: barValue,
                    minHeight: 8,
                    backgroundColor: Colors.white.withOpacity(0.35),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _UpBadge(),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          statusText,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Summary',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        _timeframePill(),
      ],
    );
  }

  Widget _buildSummaryGrid(double screenWidth) {
    final isWide = screenWidth >= 600;
    final isSmall = screenWidth < 360;

    final total = statistics!.totalTasks;
    final completed = statistics!.completedTasks;
    final pending = statistics!.pendingTasks;
    final overdue = statistics!.overdueTasks;

    final totalDelta =
    total == 0 ? 'No tasks created' : '$completed of $total completed';
    const totalDeltaColor = AppColors.primaryDark;

    final completedDelta = total == 0
        ? '0% completed'
        : '${((completed / total) * 100).round()}% of total';
    const completedDeltaColor = Color(0xFF16A34A);

    final pendingDelta = total == 0
        ? 'No pending tasks'
        : '${((pending / total) * 100).round()}% of total';
    const pendingDeltaColor = Color(0xFFE08A1F);

    final overdueDelta = overdue == 0
        ? 'No overdue tasks 👍'
        : '$overdue task${overdue > 1 ? "s" : ""} overdue';
    final overdueDeltaColor =
    overdue == 0 ? const Color(0xFF16A34A) : AppColors.error;

    return GridView.count(
      crossAxisCount: isWide ? 4 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
      childAspectRatio: isWide ? 1.0 : (isSmall ? 0.82 : 0.92),
      children: [
        _SummaryCard(
          icon: Icons.assignment_turned_in_rounded,
          iconBg: AppColors.primary,
          iconColor: AppColors.buttonText,
          value: '$total',
          label: 'Total Tasks',
          delta: totalDelta,
          deltaColor: totalDeltaColor,
        ),
        _SummaryCard(
          icon: Icons.check_rounded,
          iconBg: const Color(0xFF4CD97B),
          iconColor: Colors.white,
          value: '$completed',
          label: 'Completed',
          delta: completedDelta,
          deltaColor: completedDeltaColor,
        ),
        _SummaryCard(
          icon: Icons.access_time_rounded,
          iconBg: const Color(0xFFFFA53E),
          iconColor: Colors.white,
          value: '$pending',
          label: 'Pending',
          delta: pendingDelta,
          deltaColor: pendingDeltaColor,
        ),
        _SummaryCard(
          icon: Icons.close_rounded,
          iconBg: const Color(0xFFFF5C7C),
          iconColor: Colors.white,
          value: '$overdue',
          label: 'Overdue',
          delta: overdueDelta,
          deltaColor: overdueDeltaColor,
        ),
      ],
    );
  }

  Widget _buildTasksCompletedCard() {
    const maxVal = 15;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _cardTitle(Icons.bar_chart_rounded, 'Tasks Completed'),
              _timeframePill(),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 200,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 22),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [15, 10, 5, 0]
                        .map(
                          (v) => Text(
                        '$v',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textLight,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )
                        .toList(),
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        bottom: 30,
                        child: CustomPaint(
                          painter: _DashedGridPainter(),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: _chartData.map((d) {
                          final barFlex = (d.value * 100) + 1;
                          final emptyFlex = ((maxVal - d.value) * 100) + 1;

                          return Expanded(
                            child: Column(
                              children: [
                                Text(
                                  '${d.value}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Expanded(
                                          flex: emptyFlex,
                                          child: const SizedBox(),
                                        ),
                                        Expanded(
                                          flex: barFlex,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              borderRadius:
                                              const BorderRadius.vertical(
                                                top: Radius.circular(10),
                                                bottom: Radius.circular(4),
                                              ),
                                              gradient: const LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  AppColors.gradientStart,
                                                  AppColors.gradientEnd,
                                                ],
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppColors.primary
                                                      .withOpacity(0.3),
                                                  blurRadius: 6,
                                                  offset:
                                                  const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    d.label,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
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

  Widget _buildCategoryCard(double screenWidth) {
    final total = _categories.fold<int>(0, (sum, c) => sum + c.count);
    final isSmall = screenWidth < 360;
    final donutSize = isSmall ? 110.0 : 130.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(Icons.donut_large_rounded, 'Tasks by Category'),
          const SizedBox(height: 22),
          if (total == 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: SizedBox(
                  width: donutSize,
                  height: donutSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: Size(donutSize, donutSize),
                        painter: _DonutChartPainter(_categories),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '0',
                            style: TextStyle(
                              fontSize: isSmall ? 22 : 26,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Text(
                            'Total',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                SizedBox(
                  width: donutSize,
                  height: donutSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: Size(donutSize, donutSize),
                        painter: _DonutChartPainter(_categories),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$total',
                            style: TextStyle(
                              fontSize: isSmall ? 22 : 26,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Text(
                            'Total',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: isSmall ? 12 : 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _categories
                        .map(
                          (c) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: c.color.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: c.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  c.label,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                '${c.count} (${c.percent}%)',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                        .toList(),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _UpBadge extends StatelessWidget {
  const _UpBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: Color(0xFF16A34A),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.arrow_upward_rounded,
        color: Colors.white,
        size: 13,
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String value;
  final String label;
  final String delta;
  final Color deltaColor;

  const _SummaryCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.value,
    required this.label,
    required this.delta,
    required this.deltaColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.5),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: iconBg.withOpacity(0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: iconColor, size: 19),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: deltaColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                delta,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: deltaColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayData {
  final String label;
  final int value;

  const _DayData(this.label, this.value);
}

class _CategoryData {
  final String label;
  final int count;
  final int percent;
  final Color color;

  const _CategoryData(this.label, this.count, this.percent, this.color);
}

class _DashedGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;

    const lineCount = 4;

    for (int i = 0; i < lineCount; i++) {
      final y = size.height * (i / (lineCount - 1));
      const dashWidth = 5.0;
      const dashSpace = 4.0;
      double startX = 0;

      while (startX < size.width) {
        canvas.drawLine(
          Offset(startX, y),
          Offset(startX + dashWidth, y),
          paint,
        );
        startX += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedGridPainter oldDelegate) => false;
}

class _DonutChartPainter extends CustomPainter {
  final List<_CategoryData> categories;

  _DonutChartPainter(this.categories);

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.22;
    final radius = (size.width - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);

    double startAngle = -90 * 3.1415926535 / 180;
    final total = categories.fold<int>(0, (s, c) => s + c.count);

    if (total == 0) {
      final paint = Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;

      canvas.drawCircle(center, radius, paint);
      return;
    }

    for (final c in categories) {
      final sweep = (c.count / total) * 2 * 3.1415926535;

      final paint = Paint()
        ..color = c.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep - 0.05,
        false,
        paint,
      );

      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) => true;
}