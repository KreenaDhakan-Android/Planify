
import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';
import 'package:planify/screens/intro/welcome_screen.dart';

class GetStartedScreen extends StatefulWidget {
  const GetStartedScreen({super.key});

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _floatController;
  late final AnimationController _checkController;

  late final Animation<double> _floatAnimation;
  late final Animation<double> _illustrationScale;
  late final Animation<double> _glowAnimation;
  late final Animation<double> _checkAnimation;

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward();

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _floatAnimation = Tween<double>(
      begin: -8,
      end: 8,
    ).animate(
      CurvedAnimation(
        parent: _floatController,
        curve: Curves.easeInOut,
      ),
    );

    _illustrationScale = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(
          0.1,
          0.6,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    _glowAnimation = Tween<double>(
      begin: 0.12,
      end: 0.30,
    ).animate(
      CurvedAnimation(
        parent: _floatController,
        curve: Curves.easeInOut,
      ),
    );

    _checkAnimation = CurvedAnimation(
      parent: _checkController,
      curve: Curves.elasticOut,
    );

    _entryController.addStatusListener((status) {
      if (status == AnimationStatus.completed &&
          mounted &&
          !_checkController.isAnimating &&
          _checkController.value == 0) {
        _checkController.forward();
      }
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    _floatController.dispose();
    _checkController.dispose();
    super.dispose();
  }

  // Fade + slide-up reveal within a part of the entry animation.
  Widget _reveal({
    required double begin,
    required double end,
    required Widget child,
    Offset offset = const Offset(0, 0.15),
  }) {
    final curved = _entryController.drive(
      CurveTween(
        curve: Interval(
          begin,
          end,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: curved.drive(
          Tween<Offset>(
            begin: offset,
            end: Offset.zero,
          ),
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;

    final horizontalPadding =
    (width * 0.06).clamp(16.0, 24.0).toDouble();

    final illustrationHeight =
    (height * 0.32).clamp(200.0, 300.0).toDouble();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.gradientStart,
                  AppColors.primary,
                  AppColors.gradientEnd,
                ],
              ),
            ),
          ),

          // Decorative Bubbles
          Positioned(
            top: -height * 0.10,
            left: -width * 0.18,
            child: _bubble(
              (width * 0.55).clamp(180.0, 300.0),
              0.08,
            ),
          ),
          Positioned(
            bottom: height * 0.28,
            right: -width * 0.22,
            child: _bubble(
              (width * 0.65).clamp(200.0, 320.0),
              0.06,
            ),
          ),
          Positioned(
            top: height * 0.30,
            right: width * 0.10,
            child: _bubble(40, 0.12),
          ),
          Positioned(
            bottom: height * 0.14,
            left: width * 0.05,
            child: _bubble(24, 0.15),
          ),

          // Main Content
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 550),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 16,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),

                        // Logo Header
                        _reveal(
                          begin: 0.0,
                          end: 0.3,
                          offset: const Offset(0, -0.3),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: AppColors.surface,
                                child: Icon(
                                  Icons.check_circle,
                                  color: AppColors.primaryDark,
                                  size: 24,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text(
                                "Planify",
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Animated Task Illustration
                        FadeTransition(
                          opacity: _entryController.drive(
                            CurveTween(
                              curve: const Interval(
                                0.1,
                                0.5,
                                curve: Curves.easeOut,
                              ),
                            ),
                          ),
                          child: ScaleTransition(
                            scale: _illustrationScale,
                            child: AnimatedBuilder(
                              animation: Listenable.merge([
                                _floatAnimation,
                                _glowAnimation,
                              ]),
                              builder: (context, child) {
                                return Transform.translate(
                                  offset: Offset(
                                    0,
                                    _floatAnimation.value,
                                  ),
                                  child: child,
                                );
                              },
                              child: SizedBox(
                                height: illustrationHeight,
                                width: double.infinity,
                                child: Stack(
                                  alignment: Alignment.center,
                                  clipBehavior: Clip.none,
                                  children: [
                                    // Pulsing background glow
                                    AnimatedBuilder(
                                      animation: _glowAnimation,
                                      builder: (context, child) {
                                        return Container(
                                          width: illustrationHeight * 0.85,
                                          height: illustrationHeight * 0.85,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppColors.surface
                                                .withOpacity(
                                              _glowAnimation.value,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColors.surface
                                                    .withOpacity(
                                                  _glowAnimation.value,
                                                ),
                                                blurRadius: 45,
                                                spreadRadius: 8,
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),

                                    // Main checklist card
                                    Container(
                                      width: illustrationHeight * 0.67,
                                      padding: const EdgeInsets.all(18),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius:
                                        BorderRadius.circular(24),
                                        border: Border.all(
                                          color: AppColors.borderYellow
                                              .withOpacity(0.8),
                                          width: 1.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.shadow
                                                .withOpacity(0.18),
                                            blurRadius: 25,
                                            offset: const Offset(0, 12),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // Card header
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                const EdgeInsets.all(9),
                                                decoration: BoxDecoration(
                                                  color: AppColors.primary
                                                      .withOpacity(0.18),
                                                  borderRadius:
                                                  BorderRadius.circular(
                                                    12,
                                                  ),
                                                ),
                                                child: const Icon(
                                                  Icons
                                                      .calendar_month_rounded,
                                                  color:
                                                  AppColors.textPrimary,
                                                  size: 25,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              const Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'My Tasks',
                                                      style: TextStyle(
                                                        color: AppColors
                                                            .textPrimary,
                                                        fontSize: 15,
                                                        fontWeight:
                                                        FontWeight.bold,
                                                      ),
                                                    ),
                                                    SizedBox(height: 3),
                                                    Text(
                                                      'Stay organized',
                                                      style: TextStyle(
                                                        color: AppColors
                                                            .textSecondary,
                                                        fontSize: 10,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),

                                          const SizedBox(height: 18),

                                          // Animated checklist rows
                                          _TaskRow(
                                            title: 'Plan your day',
                                            color: AppColors.primaryDark,
                                          ),
                                          const SizedBox(height: 12),
                                          _TaskRow(
                                            title: 'Stay focused',
                                            color: AppColors.primaryDark,
                                          ),
                                          const SizedBox(height: 12),
                                          _TaskRow(
                                            title: 'Reach your goals',
                                            color: AppColors.primaryDark,
                                          ),

                                          const SizedBox(height: 16),

                                          // Animated completion indicator
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: ScaleTransition(
                                              scale: _checkAnimation,
                                              child: Container(
                                                padding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 7,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.primary
                                                      .withOpacity(0.25),
                                                  borderRadius:
                                                  BorderRadius.circular(
                                                    20,
                                                  ),
                                                ),
                                                child: const Row(
                                                  mainAxisSize:
                                                  MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.check_circle,
                                                      color: AppColors
                                                          .textPrimary,
                                                      size: 15,
                                                    ),
                                                    SizedBox(width: 5),
                                                    Text(
                                                      'All set!',
                                                      style: TextStyle(
                                                        color: AppColors
                                                            .textPrimary,
                                                        fontSize: 11,
                                                        fontWeight:
                                                        FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Floating calendar icon
                                    Positioned(
                                      top: illustrationHeight * 0.05,
                                      left: illustrationHeight * 0.02,
                                      child: _floatingIcon(
                                        icon: Icons.calendar_month_rounded,
                                        size: 48,
                                        backgroundColor: AppColors.surface,
                                        rotation: -0.12,
                                      ),
                                    ),

                                    // Floating target icon
                                    Positioned(
                                      top: illustrationHeight * 0.10,
                                      right: illustrationHeight * 0.01,
                                      child: _floatingIcon(
                                        icon: Icons.track_changes_rounded,
                                        size: 46,
                                        backgroundColor: AppColors.surface,
                                        rotation: 0.12,
                                      ),
                                    ),

                                    // Floating timer icon
                                    Positioned(
                                      bottom: illustrationHeight * 0.05,
                                      right: illustrationHeight * 0.03,
                                      child: _floatingIcon(
                                        icon: Icons.timer_rounded,
                                        size: 42,
                                        backgroundColor: AppColors.surface,
                                        rotation: -0.10,
                                      ),
                                    ),

                                    // Floating sparkle
                                    Positioned(
                                      bottom: illustrationHeight * 0.08,
                                      left: illustrationHeight * 0.02,
                                      child: Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 30,
                                        color: AppColors.textPrimary
                                            .withOpacity(0.8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        _reveal(
                          begin: 0.35,
                          end: 0.65,
                          child: const Text(
                            "Plan Better.\nAchieve More.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              height: 1.2,
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        _reveal(
                          begin: 0.45,
                          end: 0.75,
                          child: const Text(
                            "Organize your tasks, stay focused\nand achieve more every day.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Feature Chips
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: [
                            _reveal(
                              begin: 0.55,
                              end: 0.8,
                              offset: const Offset(0, 0.4),
                              child: const _FeatureChip(
                                icon: Icons.task_alt,
                                label: "Smart Tasks",
                              ),
                            ),
                            _reveal(
                              begin: 0.62,
                              end: 0.87,
                              offset: const Offset(0, 0.4),
                              child: const _FeatureChip(
                                icon: Icons.calendar_month,
                                label: "Daily Planner",
                              ),
                            ),
                            _reveal(
                              begin: 0.69,
                              end: 0.94,
                              offset: const Offset(0, 0.4),
                              child: const _FeatureChip(
                                icon: Icons.fingerprint,
                                label: "Biometric Lock",
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 36),

                        // Action Button
                        _reveal(
                          begin: 0.75,
                          end: 1.0,
                          offset: const Offset(0, 0.5),
                          child: SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.textPrimary,
                                foregroundColor: AppColors.surface,
                                elevation: 8,
                                shadowColor: AppColors.shadow,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                    const WelcomeScreen(),
                                  ),
                                );
                              },
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.rocket_launch,
                                    size: 22,
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    "Get Started",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(
                                    Icons.arrow_forward,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        FadeTransition(
                          opacity: _entryController.drive(
                            CurveTween(
                              curve: const Interval(
                                0.85,
                                1.0,
                                curve: Curves.easeIn,
                              ),
                            ),
                          ),
                          child: const Text(
                            "Start organizing your day today",
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Floating illustration icons
  Widget _floatingIcon({
    required IconData icon,
    required double size,
    required Color backgroundColor,
    double rotation = 0,
  }) {
    return Transform.rotate(
      angle: rotation,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: AppColors.borderYellow,
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withOpacity(0.15),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Icon(
          icon,
          color: AppColors.textPrimary,
          size: size * 0.52,
        ),
      ),
    );
  }

  static Widget _bubble(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface.withOpacity(opacity),
        boxShadow: [
          BoxShadow(
            color: AppColors.surface.withOpacity(opacity),
            blurRadius: 40,
            spreadRadius: 5,
          ),
        ],
      ),
    );
  }
}

// Individual task row
class _TaskRow extends StatelessWidget {
  final String title;
  final Color color;

  const _TaskRow({
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color.withOpacity(0.18),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: color,
              width: 1.2,
            ),
          ),
          child: Icon(
            Icons.check_rounded,
            color: color,
            size: 13,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Container(
            height: 7,
            decoration: BoxDecoration(
              color: AppColors.textSecondary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: title.length / 22,
              child: Container(
                decoration: BoxDecoration(
                  color: color.withOpacity(0.48),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.borderYellow,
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
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: AppColors.textPrimary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
