import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';
import 'package:planify/database_helper/DatabaseHelper.dart';
import 'package:planify/screens/intro/get_started_screen.dart';
import 'package:planify/screens/home/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:planify/screens/pin/create_pin_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  final TextEditingController nameController = TextEditingController();
  String? profileImagePath;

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

    _floatAnimation = Tween<double>(begin: -6, end: 6).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    _illustrationScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOutBack),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    _entryController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  Future<void> saveUserName(String name) async {
    // 1. Save to DatabaseHelper so ProfileScreen and HomeScreen display it
    await DatabaseHelper.instance.saveUserName(name);

    // 2. Also save to SharedPreferences if needed
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString("user_name", name);
  }

  // Fade + slide reveal within a part of the entry animation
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

    return Scaffold(
      backgroundColor: AppColors.background,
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
                  AppColors.surfaceYellow.withOpacity(0.55),
                ],
              ),
            ),
          ),

          // Soft decorative circles
          Positioned(
            top: -height * 0.08,
            right: -width * 0.20,
            child: _softCircle((width * 0.55).clamp(180.0, 300.0), 0.35),
          ),
          Positioned(
            bottom: -height * 0.06,
            left: -width * 0.22,
            child: _softCircle((width * 0.60).clamp(200.0, 320.0), 0.28),
          ),

          // Small accent dots
          Positioned(
            top: height * 0.16,
            left: width * 0.08,
            child: _dot(14, 0.35),
          ),
          Positioned(
            top: height * 0.34,
            right: width * 0.07,
            child: _dot(10, 0.45),
          ),
          Positioned(
            bottom: height * 0.20,
            left: width * 0.06,
            child: _dot(12, 0.30),
          ),

          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Logo + tagline
                      _reveal(
                        begin: 0.0,
                        end: 0.35,
                        offset: const Offset(0, -0.25),
                        child: Column(
                          children: [
                            Center(
                              child: Image.asset(
                                "assets/images/app_logo.png",
                                height: 100,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      width: 80,
                                      height: 80,
                                      decoration: const BoxDecoration(
                                        color: AppColors.surfaceYellow,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.task_alt_rounded,
                                        size: 44,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: AppColors.borderYellow,
                                ),
                              ),
                              child: const Text(
                                "Plan • Organize • Achieve",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryDark,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      _reveal(
                        begin: 0.2,
                        end: 0.5,
                        child: const Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: "Welcome to "),
                              TextSpan(
                                text: "Planify",
                                style: TextStyle(
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              TextSpan(text: "!"),
                            ],
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      _reveal(
                        begin: 0.3,
                        end: 0.6,
                        child: const Text(
                          "Let's get started by setting up\nyour personalized experience",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Illustration (animated welcome scene + float)
                      FadeTransition(
                        opacity: _entryController.drive(
                          CurveTween(
                            curve: const Interval(
                              0.3,
                              0.65,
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
                            child: const _WelcomeAnimation(),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Form card: label + text field + button
                      _reveal(
                        begin: 0.5,
                        end: 0.9,
                        offset: const Offset(0, 0.2),
                        child: Container(
                          width: double.infinity,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.surface,
                                AppColors.surfaceYellow.withOpacity(0.55),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: AppColors.borderYellow.withOpacity(0.8),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.shadow.withOpacity(0.18),
                                blurRadius: 30,
                                offset: const Offset(0, 14),
                              ),
                              BoxShadow(
                                color: AppColors.surfaceYellow
                                    .withOpacity(0.6),
                                blurRadius: 20,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              // Decorative corner circle
                              Positioned(
                                top: -40,
                                right: -40,
                                child: Container(
                                  width: 130,
                                  height: 130,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.primary
                                        .withOpacity(0.10),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: -30,
                                left: -30,
                                child: Container(
                                  width: 90,
                                  height: 90,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.surfaceYellow
                                        .withOpacity(0.7),
                                  ),
                                ),
                              ),

                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  22,
                                  20,
                                  20,
                                ),
                                child: Column(
                                  children: [
                                    // Header: icon badge + title + subtitle
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            padding:
                                            const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color:
                                              AppColors.surfaceYellow,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color:
                                                AppColors.borderYellow,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppColors.primary
                                                      .withOpacity(0.25),
                                                  blurRadius: 12,
                                                  offset:
                                                  const Offset(0, 4),
                                                ),
                                              ],
                                            ),
                                            child: const Icon(
                                              Icons.waving_hand_rounded,
                                              size: 20,
                                              color:
                                              AppColors.primaryDark,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          const Column(
                                            crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                "What's your name?",
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  color:
                                                  AppColors.textPrimary,
                                                  fontWeight:
                                                  FontWeight.w700,
                                                ),
                                              ),
                                              SizedBox(height: 2),
                                              Text(
                                                "We'll personalize Planify for you",
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors
                                                      .textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 16),

                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius:
                                        BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.shadow
                                                .withOpacity(0.10),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: TextField(
                                        controller: nameController,
                                        cursorColor:
                                        AppColors.primaryDark,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          color: AppColors.textPrimary,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: "Enter your name",
                                          hintStyle: const TextStyle(
                                            fontSize: 14,
                                            color: AppColors.textLight,
                                          ),
                                          contentPadding:
                                          const EdgeInsets.symmetric(
                                            vertical: 16,
                                            horizontal: 16,
                                          ),
                                          prefixIcon: Padding(
                                            padding:
                                            const EdgeInsets.all(8),
                                            child: Container(
                                              width: 32,
                                              height: 32,
                                              decoration:
                                              const BoxDecoration(
                                                color: AppColors
                                                    .surfaceYellow,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons
                                                    .perm_identity_sharp,
                                                color: AppColors
                                                    .primaryDark,
                                                size: 20,
                                              ),
                                            ),
                                          ),
                                          filled: true,
                                          fillColor: AppColors.surface,
                                          enabledBorder:
                                          OutlineInputBorder(
                                            borderRadius:
                                            BorderRadius.circular(16),
                                            borderSide: const BorderSide(
                                              color:
                                              AppColors.borderYellow,
                                            ),
                                          ),
                                          focusedBorder:
                                          OutlineInputBorder(
                                            borderRadius:
                                            BorderRadius.circular(16),
                                            borderSide: const BorderSide(
                                              color:
                                              AppColors.primaryDark,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Live greeting under the field
                                    ValueListenableBuilder<
                                        TextEditingValue>(
                                      valueListenable: nameController,
                                      builder: (context, value, _) {
                                        final name = value.text.trim();
                                        return AnimatedSize(
                                          duration: const Duration(
                                            milliseconds: 250,
                                          ),
                                          curve: Curves.easeOut,
                                          child: AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 250,
                                            ),
                                            child: name.isEmpty
                                                ? const SizedBox(
                                              key: ValueKey("no_name"),
                                              width: double.infinity,
                                            )
                                                : Padding(
                                              key: const ValueKey(
                                                "has_name",
                                              ),
                                              padding:
                                              const EdgeInsets.only(
                                                top: 14,
                                              ),
                                              child: Container(
                                                padding:
                                                const EdgeInsets
                                                    .symmetric(
                                                  horizontal: 14,
                                                  vertical: 8,
                                                ),
                                                decoration:
                                                BoxDecoration(
                                                  color: AppColors
                                                      .surfaceYellow
                                                      .withOpacity(
                                                    0.8,
                                                  ),
                                                  borderRadius:
                                                  BorderRadius
                                                      .circular(20),
                                                  border: Border.all(
                                                    color: AppColors
                                                        .borderYellow
                                                        .withOpacity(
                                                      0.8,
                                                    ),
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                  MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .auto_awesome,
                                                      size: 16,
                                                      color: AppColors
                                                          .primaryDark,
                                                    ),
                                                    const SizedBox(
                                                      width: 6,
                                                    ),
                                                    Flexible(
                                                      child: Text(
                                                        "Nice to meet you, $name!",
                                                        maxLines: 1,
                                                        overflow:
                                                        TextOverflow
                                                            .ellipsis,
                                                        style:
                                                        const TextStyle(
                                                          fontSize: 14,
                                                          fontWeight:
                                                          FontWeight
                                                              .w600,
                                                          color: AppColors
                                                              .textPrimary,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),

                                    const SizedBox(height: 20),

                                    // Continue button
                                    Container(
                                      width: double.infinity,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        borderRadius:
                                        BorderRadius.circular(18),
                                        gradient: const LinearGradient(
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                          colors: [
                                            AppColors.primary,
                                            AppColors.primaryDark,
                                          ],
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primary
                                                .withOpacity(0.45),
                                            blurRadius: 18,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: ElevatedButton(
                                        onPressed: () async {
                                          FocusScope.of(context)
                                              .unfocus();

                                          String userName =
                                          nameController.text.trim();

                                          if (userName.isEmpty) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                behavior: SnackBarBehavior
                                                    .floating,
                                                margin:
                                                const EdgeInsets.all(
                                                  16,
                                                ),
                                                shape:
                                                RoundedRectangleBorder(
                                                  borderRadius:
                                                  BorderRadius
                                                      .circular(12),
                                                ),
                                                content: const Text(
                                                  "Please enter your name",
                                                ),
                                              ),
                                            );
                                            return;
                                          }

                                          await saveUserName(userName);

                                          if (!mounted) return;

                                          Navigator.pushReplacement(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  CreatePinScreen(
                                                    onDone: () {
                                                      Navigator
                                                          .pushReplacement(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder:
                                                              (context) =>
                                                          const HomeScreen(),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                            ),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                          Colors.transparent,
                                          foregroundColor:
                                          AppColors.buttonText,
                                          shadowColor:
                                          Colors.transparent,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(18),
                                          ),
                                        ),
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            const Center(
                                              child: Text(
                                                "Continue",
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  color: AppColors
                                                      .buttonText,
                                                  fontWeight:
                                                  FontWeight.bold,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                            ),
                                            Align(
                                              alignment:
                                              Alignment.centerRight,
                                              child: Container(
                                                padding:
                                                const EdgeInsets.all(
                                                  6,
                                                ),
                                                decoration:
                                                BoxDecoration(
                                                  color: AppColors
                                                      .buttonText
                                                      .withOpacity(0.18),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons
                                                      .arrow_forward_rounded,
                                                  color: AppColors
                                                      .buttonText,
                                                  size: 20,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Privacy pill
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
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.borderYellow.withOpacity(0.6),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                              SizedBox(width: 6),
                              Text(
                                "Your data is private and secure",
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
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
        ],
      ),
    );
  }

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

  Widget _dot(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary.withOpacity(opacity),
      ),
    );
  }
}

/// Animated welcome scene: a mini planner card whose tasks tick off one by
/// one, a filling progress bar, a success badge, floating feature chips,
/// a breathing glow and twinkling sparkles. Loops seamlessly.
class _WelcomeAnimation extends StatefulWidget {
  const _WelcomeAnimation();

  @override
  State<_WelcomeAnimation> createState() => _WelcomeAnimationState();
}

class _WelcomeAnimationState extends State<_WelcomeAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const double _boxWidth = 250;
  static const double _boxHeight = 230;
  static const double _cardWidth = 170;
  static const double _cardHeight = 158;

  // [alignX, alignY, size, phase]
  static const List<List<double>> _sparkles = [
    [-0.78, -0.45, 14, 0.00],
    [0.92, 0.10, 11, 0.30],
    [-0.55, 0.80, 12, 0.60],
    [0.60, 0.88, 10, 0.85],
    [0.10, -0.98, 12, 0.45],
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Progress (0..1) of t inside the window [a, b]
  double _seg(double t, double a, double b) {
    return ((t - a) / (b - a)).clamp(0.0, 1.0).toDouble();
  }

  Widget _taskRow(double done, double barFactor) {
    final pop = Curves.easeOutBack.transform(done);

    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(AppColors.surface, AppColors.primary, done),
            border: Border.all(
              color: Color.lerp(
                AppColors.borderYellow,
                AppColors.primary,
                done,
              )!,
              width: 1.6,
            ),
          ),
          child: Transform.scale(
            scale: pop,
            child: const Icon(
              Icons.check_rounded,
              size: 15,
              color: AppColors.buttonText,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: barFactor,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: Color.lerp(
                    AppColors.surfaceYellow,
                    AppColors.borderYellow.withOpacity(0.5),
                    done,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip(IconData icon, {double size = 36}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderYellow),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.18),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Icon(
        icon,
        size: size * 0.5,
        color: AppColors.primaryDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _boxWidth,
      height: _boxHeight,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final twoPi = 2 * math.pi;

          // Fade everything back at the end so the loop restarts cleanly
          final reset = 1 - _seg(t, 0.92, 1.0);

          final d1 = _seg(t, 0.12, 0.22) * reset;
          final d2 = _seg(t, 0.32, 0.42) * reset;
          final d3 = _seg(t, 0.52, 0.62) * reset;
          final progress = (d1 + d2 + d3) / 3;

          final badge =
              Curves.easeOutBack.transform(_seg(t, 0.66, 0.76)) * reset;

          final glowScale = 1 + 0.06 * math.sin(t * twoPi);
          final allDone = _seg(t, 0.62, 0.72) * reset;

          return Stack(
            alignment: Alignment.center,
            children: [
              // Breathing glow
              Transform.scale(
                scale: glowScale,
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceYellow.withOpacity(0.75),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.surfaceYellow.withOpacity(0.8),
                        blurRadius: 50,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                ),
              ),

              // Twinkling sparkles
              for (final s in _sparkles)
                Align(
                  alignment: Alignment(s[0], s[1]),
                  child: Builder(
                    builder: (context) {
                      final tw =
                          0.5 + 0.5 * math.sin(twoPi * (t * 2 + s[3]));
                      return Opacity(
                        opacity: (0.25 + 0.75 * tw).clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: 0.5 + 0.5 * tw,
                          child: Icon(
                            Icons.star_rounded,
                            size: s[2],
                            color: AppColors.primary,
                          ),
                        ),
                      );
                    },
                  ),
                ),

              // Floating chip: calendar (top right)
              Align(
                alignment: const Alignment(1.0, -0.92),
                child: Transform.translate(
                  offset: Offset(0, math.sin(t * twoPi) * 5),
                  child: _chip(Icons.calendar_month),
                ),
              ),

              // Floating chip: fingerprint (left)
              Align(
                alignment: const Alignment(-1.0, -0.15),
                child: Transform.translate(
                  offset: Offset(0, math.sin(t * twoPi + 2.1) * 5),
                  child: _chip(Icons.fingerprint, size: 34),
                ),
              ),

              // Floating chip: bell (bottom right, gently ringing)
              Align(
                alignment: const Alignment(0.98, 0.78),
                child: Transform.translate(
                  offset: Offset(0, math.sin(t * twoPi + 4.2) * 5),
                  child: Transform.rotate(
                    angle: math.sin(t * twoPi * 3) * 0.22,
                    alignment: Alignment.topCenter,
                    child: _chip(Icons.notifications_active_rounded),
                  ),
                ),
              ),

              // Planner card
              Container(
                width: _cardWidth,
                height: _cardHeight,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Color.lerp(
                      AppColors.borderYellow,
                      AppColors.primary,
                      allDone,
                    )!,
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadow.withOpacity(0.16),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.35 * allDone),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Header: waving hand + progress bar
                    Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceYellow,
                            shape: BoxShape.circle,
                          ),
                          child: Transform.rotate(
                            angle: math.sin(t * twoPi * 4) * 0.3,
                            alignment: Alignment.bottomCenter,
                            child: const Icon(
                              Icons.waving_hand_rounded,
                              size: 15,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              height: 8,
                              color: AppColors.surfaceYellow,
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: progress.clamp(0.0, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    _taskRow(d1, 0.90),
                    const SizedBox(height: 10),
                    _taskRow(d2, 0.68),
                    const SizedBox(height: 10),
                    _taskRow(d3, 0.80),
                  ],
                ),
              ),

              // Success badge on the card corner
              Align(
                alignment: const Alignment(0.62, -0.70),
                child: Transform.scale(
                  scale: badge,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.surface,
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.shadow.withOpacity(0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.done_all_rounded,
                      size: 16,
                      color: AppColors.buttonText,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}