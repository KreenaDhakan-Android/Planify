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
  late final Animation<double> _floatAnimation;
  late final Animation<double> _illustrationScale;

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

    _floatAnimation = Tween<double>(begin: -8, end: 8).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    _illustrationScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.1, 0.6, curve: Curves.easeOutBack),
      ),
    );
  }

  @override
  void dispose() {
    _entryController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  // Fade + slide-up reveal within a part of the entry animation
  Widget _reveal({
    required double begin,
    required double end,
    required Widget child,
    Offset offset = const Offset(0, 0.15),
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
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    final horizontalPadding =
    (width * 0.06).clamp(16.0, 24.0).toDouble();
    final illustrationHeight = (height * 0.32).clamp(200.0, 300.0).toDouble();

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
            child: bubble(
              (width * 0.55).clamp(180.0, 300.0),
              .08,
            ),
          ),
          Positioned(
            bottom: height * 0.28,
            right: -width * 0.22,
            child: bubble(
              (width * 0.65).clamp(200.0, 320.0),
              .06,
            ),
          ),
          Positioned(
            top: height * 0.30,
            right: width * 0.10,
            child: bubble(40, .12),
          ),
          Positioned(
            bottom: height * 0.14,
            left: width * 0.05,
            child: bubble(24, .15),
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

                        // Main Illustration (glow + float)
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
                              animation: _floatAnimation,
                              builder: (context, child) {
                                return Transform.translate(
                                  offset: Offset(0, _floatAnimation.value),
                                  child: child,
                                );
                              },
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Soft glow behind illustration
                                  Container(
                                    width: illustrationHeight * 0.85,
                                    height: illustrationHeight * 0.85,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color:
                                      AppColors.surface.withOpacity(0.18),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.surface
                                              .withOpacity(0.25),
                                          blurRadius: 60,
                                          spreadRadius: 10,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Image.asset(
                                    "assets/images/get_started_screen_logo.png",
                                    height: illustrationHeight,
                                    width: double.infinity,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                        Container(
                                          height: 180,
                                          width: 180,
                                          decoration: BoxDecoration(
                                            color: AppColors.surface
                                                .withOpacity(0.25),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.rocket_launch_rounded,
                                            size: 80,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                  ),
                                ],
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

  static Widget bubble(double size, double opacity) {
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