
import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';

void main() {
  runApp(const PlanifyApp());
}

class PlanifyApp extends StatelessWidget {
  const PlanifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Planify',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: AppColors.background,
      ),
      home: const AboutUsScreen(),
    );
  }
}

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding =
    (screenWidth * 0.04).clamp(14.0, 24.0).toDouble();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 16,
                    ),
                    child: Column(
                      children: [
                        _buildLogoSection(screenWidth),
                        const SizedBox(height: 28),
                        _buildAboutCard(screenWidth),
                        const SizedBox(height: 28),
                        _sectionDivider('What You Can Do'),
                        const SizedBox(height: 16),
                        _buildFeatureGrid(screenWidth),
                        const SizedBox(height: 20),
                        _buildMissionCard(),
                        const SizedBox(height: 20),
                        _buildHighlightsGrid(screenWidth),
                        const SizedBox(height: 28),
                        _buildFooter(),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- HEADER ----------
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back,
                color: AppColors.textPrimary,
              ),
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
          const Text(
            'About Us',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- LOGO ----------
  Widget _buildLogoSection(double screenWidth) {
    final logoSize = (screenWidth * 0.35).clamp(100.0, 150.0).toDouble();

    return Column(
      children: [
        Image.asset(
          'assets/images/finallogo.png',
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => Container(
            width: logoSize,
            height: logoSize,
            decoration: const BoxDecoration(
              color: AppColors.surfaceYellow,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.task_alt_rounded,
              size: 60,
              color: AppColors.iconPrimary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Plan Better.\nStay Focused.\nGet Things Done.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // ---------- ABOUT CARD ----------
  Widget _buildAboutCard(double screenWidth) {
    final isNarrow = screenWidth < 450;

    return _cardWrapper(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.groups_rounded,
                color: AppColors.iconPrimary,
                size: 22,
              ),
              SizedBox(width: 8),
              Text(
                'About Planify',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isNarrow) ...[
            const Text(
              'Planify is your all-in-one productivity companion designed to '
                  'help you plan, organize, and achieve your goals with ease. '
                  'From managing daily tasks to tracking your progress, Planify '
                  'keeps you focused and in control.',
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Center(child: _buildClipboardIllustration()),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  flex: 3,
                  child: Text(
                    'Planify is your all-in-one productivity companion designed to '
                        'help you plan, organize, and achieve your goals with ease. '
                        'From managing daily tasks to tracking your progress, Planify '
                        'keeps you focused and in control.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: _buildClipboardIllustration(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildClipboardIllustration() {
    return SizedBox(
      height: 130,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: const BoxDecoration(
              color: AppColors.surfaceYellow,
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 78,
            height: 100,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.primary,
                width: 2,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(3, (i) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_box,
                        color: AppColors.iconPrimary,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Container(
                          height: 3,
                          color: AppColors.primaryLight,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          Positioned(
            top: 5,
            child: Container(
              width: 26,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 20,
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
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

  // ---------- SECTION DIVIDER ----------
  Widget _sectionDivider(String title) {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: AppColors.primary.withOpacity(0.5),
            thickness: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: AppColors.primary.withOpacity(0.5),
            thickness: 1,
          ),
        ),
      ],
    );
  }

  // ---------- FEATURE GRID (What You Can Do) ----------
  Widget _buildFeatureGrid(double screenWidth) {
    final items = [
      _FeatureItem(
        Icons.assignment_turned_in_outlined,
        'Manage Tasks',
        'Add, edit and organize your tasks effortlessly.',
      ),
      _FeatureItem(
        Icons.calendar_today_outlined,
        'Plan Your Day',
        'Schedule tasks and never miss important deadlines.',
      ),
      _FeatureItem(
        Icons.bar_chart_rounded,
        'Track Progress',
        'Monitor productivity and achieve your goals.',
      ),
      _FeatureItem(
        Icons.folder_outlined,
        'Stay Organized',
        'Categorize tasks and keep everything in one place.',
      ),
    ];

    final isWide = screenWidth >= 600;
    final crossAxisCount = isWide ? 4 : 2;
    final childAspectRatio = isWide ? 0.85 : 0.78;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: childAspectRatio,
      ),
      itemBuilder: (context, index) => _smallFeatureCard(items[index]),
    );
  }

  Widget _smallFeatureCard(_FeatureItem item) {
    return _cardWrapper(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.surfaceYellow,
              shape: BoxShape.circle,
            ),
            child: Icon(
              item.icon,
              color: AppColors.iconPrimary,
              size: 22,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            item.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- MISSION CARD ----------
  Widget _buildMissionCard() {
    return _cardWrapper(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: AppColors.surfaceYellow,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.gps_fixed_rounded,
              color: AppColors.iconPrimary,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Our Mission',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'To empower people to take control of their time, stay '
                      'organized, and live a more productive and balanced life.',
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- HIGHLIGHTS GRID ----------
  Widget _buildHighlightsGrid(double screenWidth) {
    final items = [
      _FeatureItem(
        Icons.shield_outlined,
        'Secure',
        'Your data is safe and protected.',
      ),
      _FeatureItem(
        Icons.flash_on_outlined,
        'Fast',
        'Lightweight and super responsive.',
      ),
      _FeatureItem(
        Icons.favorite_border,
        'Reliable',
        'Built to support daily productivity.',
      ),
      _FeatureItem(
        Icons.star_border_rounded,
        'User Friendly',
        'Simple, clean and easy to use.',
      ),
    ];

    final isWide = screenWidth >= 600;
    final crossAxisCount = isWide ? 4 : 2;
    final childAspectRatio = isWide ? 1.15 : 0.95;

    return _cardWrapper(
      padding: const EdgeInsets.all(14),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisSpacing: 12,
          crossAxisSpacing: 8,
          childAspectRatio: childAspectRatio,
        ),
        itemBuilder: (context, index) {
          final item = items[index];
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceYellow,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  item.icon,
                  color: AppColors.iconPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                  height: 1.25,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------- FOOTER ----------
  Widget _buildFooter() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Text(
              'Thank you for choosing Planify! ',
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
            Icon(
              Icons.favorite,
              color: AppColors.iconPrimary,
              size: 16,
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Version 1.0.0',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // ---------- REUSABLE CARD WRAPPER ----------
  Widget _cardWrapper({
    required Widget child,
    EdgeInsetsGeometry? padding,
  }) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ---------- MODEL ----------
class _FeatureItem {
  final IconData icon;
  final String title;
  final String description;

  _FeatureItem(this.icon, this.title, this.description);
}
