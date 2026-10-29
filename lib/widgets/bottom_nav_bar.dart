
import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';

class BottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const BottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  static const double maxBodyWidth = 750;

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      color: AppColors.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: maxBodyWidth,
          ),
          child: SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(
                  Icons.home,
                  'Home',
                  index: 0,
                ),
                _navItem(
                  Icons.calendar_today_outlined,
                  'Calendar',
                  index: 1,
                ),
                _navItem(
                  Icons.bar_chart,
                  'Stats',
                  index: 3,
                ),
                _navItem(
                  Icons.sticky_note_2_outlined,
                  'Notes',
                  index: 2,
                ),
                _navItem(
                  Icons.person_outline,
                  'Profile',
                  index: 4,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(
      IconData icon,
      String label, {
        required int index,
      }) {
    final active = selectedIndex == index;

    final color = active
        ? AppColors.primaryDark
        : AppColors.textSecondary;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          onTabSelected(index);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: color,
              size: 22,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight:
                active ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
