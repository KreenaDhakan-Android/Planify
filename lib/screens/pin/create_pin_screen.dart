
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:planify/core/constants/app_colors.dart';
import 'package:planify/screens/home/home_screen.dart';

// Secure PIN Storage
class PinStorage {
  static const _storage = FlutterSecureStorage();

  static const _key = 'app_pin';

  static Future<void> savePin(String pin) async {
    await _storage.write(key: _key, value: pin);
  }

  static Future<String?> getPin() async {
    return await _storage.read(key: _key);
  }

  static Future<bool> hasPin() async {
    String? pin = await getPin();

    return pin != null;
  }

  static Future<void> clearPin() async {
    await _storage.delete(key: _key);
  }
}

enum _Stage { create, confirm }

class CreatePinScreen extends StatefulWidget {
  final VoidCallback onDone;
  final VoidCallback? onSkip;

  const CreatePinScreen({
    super.key,
    required this.onDone,
    this.onSkip,
  });

  @override
  State<CreatePinScreen> createState() => _CreatePinScreenState();
}

class _CreatePinScreenState extends State<CreatePinScreen>
    with TickerProviderStateMixin {
  static const int _pinLength = 4;

  // Fixed design constants
  static const double _maxContentWidth = 400;
  static const double _iconCircleSize = 64;
  static const double _dotSize = 14;
  static const double _keypadCellSpacing = 14;
  static const double _keypadRowSpacing = 16;

  _Stage _stage = _Stage.create;

  String _firstPin = "";
  String _enteredDigits = "";
  String? _errorText;

  late final AnimationController _entryController;
  late final AnimationController _pulseController;
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
  }

  @override
  void dispose() {
    _entryController.dispose();
    _pulseController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _onKeyTap(String key) {
    if (key == "del") {
      if (_enteredDigits.isNotEmpty) {
        setState(() {
          _enteredDigits = _enteredDigits.substring(
            0,
            _enteredDigits.length - 1,
          );

          _errorText = null;
        });
      }

      return;
    }

    if (_enteredDigits.length >= _pinLength) return;

    setState(() {
      _enteredDigits += key;
      _errorText = null;
    });

    if (_enteredDigits.length == _pinLength) {
      _handlePinComplete();
    }
  }

  // Save the user's decision when PIN creation is skipped.
  Future<void> _skipPinCreation() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool("is_first_time", false);

    if (!mounted) return;

    if (widget.onSkip != null) {
      widget.onSkip!();
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const HomeScreen(),
        ),
            (route) => false,
      );
    }
  }

  Future<void> _handlePinComplete() async {
    if (_stage == _Stage.create) {
      setState(() {
        _firstPin = _enteredDigits;
        _enteredDigits = "";
        _stage = _Stage.confirm;
      });
    } else {
      if (_enteredDigits == _firstPin) {
        // Save PIN securely
        await PinStorage.savePin(_enteredDigits);

        // Mark onboarding completed
        SharedPreferences prefs =
        await SharedPreferences.getInstance();

        await prefs.setBool("is_first_time", false);

        if (!mounted) return;

        widget.onDone();
      } else {
        _shakeController.forward(from: 0);

        setState(() {
          _errorText = "PINs didn't match. Try again.";
          _enteredDigits = "";
          _firstPin = "";
          _stage = _Stage.create;
        });
      }
    }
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
    bool isConfirm = _stage == _Stage.confirm;

    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;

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
            left: -width * 0.20,
            child: _softCircle(
              (width * 0.55).clamp(180.0, 300.0),
              0.35,
            ),
          ),
          Positioned(
            bottom: -height * 0.06,
            right: -width * 0.22,
            child: _softCircle(
              (width * 0.60).clamp(200.0, 320.0),
              0.28,
            ),
          ),

          // Small accent dots
          Positioned(
            top: height * 0.14,
            right: width * 0.08,
            child: _accentDot(12, 0.35),
          ),
          Positioned(
            top: height * 0.38,
            left: width * 0.06,
            child: _accentDot(10, 0.40),
          ),
          Positioned(
            bottom: height * 0.18,
            right: width * 0.07,
            child: _accentDot(14, 0.30),
          ),

          SafeArea(
            child: Column(
              children: [
                // Skip button at the top-right
                if (_stage == _Stage.create)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: 12,
                      right: 20,
                    ),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: TextButton(
                        onPressed: _skipPinCreation,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),

                // Main content scrolls if it doesn't fit
                Expanded(
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _maxContentWidth,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 8),

                            // Security Icon (glow + pulse ring)
                            _reveal(
                              begin: 0.0,
                              end: 0.35,
                              offset: const Offset(0, -0.25),
                              child: _buildSecurityIcon(),
                            ),

                            const SizedBox(height: 18),

                            // Step pills
                            _reveal(
                              begin: 0.1,
                              end: 0.4,
                              child: _buildStepPills(isConfirm),
                            ),

                            const SizedBox(height: 14),

                            _reveal(
                              begin: 0.2,
                              end: 0.5,
                              child: Column(
                                children: [
                                  AnimatedSwitcher(
                                    duration:
                                    const Duration(milliseconds: 300),
                                    child: Text(
                                      isConfirm
                                          ? "Confirm your PIN"
                                          : "Create a PIN",
                                      key: ValueKey(
                                        isConfirm
                                            ? "title_confirm"
                                            : "title_create",
                                      ),
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 6),

                                  AnimatedSwitcher(
                                    duration:
                                    const Duration(milliseconds: 300),
                                    child: Text(
                                      isConfirm
                                          ? "Enter the same PIN again"
                                          : "This keeps your tasks private.",
                                      key: ValueKey(
                                        isConfirm
                                            ? "sub_confirm"
                                            : "sub_create",
                                      ),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 28),

                            // Dots + error
                            _reveal(
                              begin: 0.3,
                              end: 0.6,
                              child: Column(
                                children: [
                                  AnimatedBuilder(
                                    animation: _shakeController,
                                    builder: (context, child) {
                                      final t = _shakeController.value;
                                      final dx =
                                          math.sin(t * math.pi * 6) *
                                              10 *
                                              (1 - t);

                                      return Transform.translate(
                                        offset: Offset(dx, 0),
                                        child: child,
                                      );
                                    },
                                    child: _buildDots(),
                                  ),

                                  AnimatedSize(
                                    duration:
                                    const Duration(milliseconds: 250),
                                    curve: Curves.easeOut,
                                    child: _errorText != null
                                        ? Padding(
                                      padding: const EdgeInsets.only(
                                        top: 14,
                                      ),
                                      child: Container(
                                        padding:
                                        const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.error
                                              .withOpacity(0.08),
                                          borderRadius:
                                          BorderRadius.circular(
                                            20,
                                          ),
                                          border: Border.all(
                                            color: AppColors.error
                                                .withOpacity(0.25),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize:
                                          MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.error_outline,
                                              size: 14,
                                              color: AppColors.error,
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                _errorText!,
                                                style: const TextStyle(
                                                  color:
                                                  AppColors.error,
                                                  fontSize: 12,
                                                  fontWeight:
                                                  FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                        : const SizedBox(
                                      width: double.infinity,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 26),

                            // Keypad card
                            _reveal(
                              begin: 0.45,
                              end: 0.95,
                              offset: const Offset(0, 0.12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 22,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface
                                      .withOpacity(0.85),
                                  borderRadius:
                                  BorderRadius.circular(28),
                                  border: Border.all(
                                    color: AppColors.borderYellow
                                        .withOpacity(0.7),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.shadow
                                          .withOpacity(0.14),
                                      blurRadius: 26,
                                      offset: const Offset(0, 12),
                                    ),
                                  ],
                                ),
                                child: _buildKeypad(),
                              ),
                            ),

                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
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

  Widget _buildSecurityIcon() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, _) {
        final p = _pulseController.value;

        return SizedBox(
          width: _iconCircleSize + 44,
          height: _iconCircleSize + 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Pulse ring
              Container(
                width: _iconCircleSize + 14 + 22 * p,
                height: _iconCircleSize + 14 + 22 * p,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceYellow
                      .withOpacity(0.55 * (1 - p)),
                  border: Border.all(
                    color: AppColors.borderYellow
                        .withOpacity(0.6 * (1 - p)),
                    width: 1.5,
                  ),
                ),
              ),

              // Badge
              Container(
                width: _iconCircleSize,
                height: _iconCircleSize,
                decoration: BoxDecoration(
                  color: AppColors.surfaceYellow,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.borderYellow,
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.35),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: AppColors.shadow.withOpacity(0.14),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  size: 28,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStepPills(bool isConfirm) {
    Widget pill(String label, bool active) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary
              : AppColors.surface.withOpacity(0.7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active
                ? AppColors.primary
                : AppColors.borderYellow,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: active
                ? AppColors.buttonText
                : AppColors.textSecondary,
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        pill("1  Create", !isConfirm),
        Container(
          width: 18,
          height: 2,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.borderYellow,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        pill("2  Confirm", isConfirm),
      ],
    );
  }

  Widget _buildDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_pinLength, (index) {
        bool filled = index < _enteredDigits.length;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          margin: const EdgeInsets.symmetric(horizontal: 9),
          width: filled ? _dotSize + 4 : _dotSize,
          height: filled ? _dotSize + 4 : _dotSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled
                ? AppColors.primary
                : Colors.transparent,
            border: filled
                ? null
                : Border.all(
              color: AppColors.borderYellow,
              width: 2,
            ),
            boxShadow: filled
                ? [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.5),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            ]
                : null,
          ),
        );
      }),
    );
  }

  Widget _buildKeypad() {
    const keys = [
      "1", "2", "3",
      "4", "5", "6",
      "7", "8", "9",
      "", "0", "del",
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: _keypadRowSpacing,
      crossAxisSpacing: _keypadCellSpacing,
      children: keys.map((key) {
        if (key == "") {
          return const SizedBox();
        }

        if (key == "del") {
          return InkResponse(
            onTap: () {
              _onKeyTap("del");
            },
            radius: 36,
            child: const Center(
              child: Icon(
                Icons.backspace_outlined,
                color: AppColors.textSecondary,
              ),
            ),
          );
        }

        return Material(
          color: AppColors.surface,
          elevation: 3,
          shadowColor: AppColors.shadow,
          shape: const CircleBorder(
            side: BorderSide(
              color: AppColors.border,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            splashColor: AppColors.surfaceYellow,
            highlightColor:
            AppColors.surfaceYellow.withOpacity(0.6),
            onTap: () {
              _onKeyTap(key);
            },
            child: Container(
              alignment: Alignment.center,
              child: Text(
                key,
                style: const TextStyle(
                  fontSize: 22,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
