import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';
import 'package:planify/screens/home/home_screen.dart';
import 'package:planify/screens/pin/create_pin_screen.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VerifyPinScreen extends StatefulWidget {
  const VerifyPinScreen({super.key});

  @override
  State<VerifyPinScreen> createState() => _VerifyPinScreenState();
}

class _VerifyPinScreenState extends State<VerifyPinScreen>
    with TickerProviderStateMixin {
  final TextEditingController pinController = TextEditingController();
  final FocusNode pinFocusNode = FocusNode();
  final LocalAuthentication auth = LocalAuthentication();

  bool isLoading = false;
  bool isAuthenticating = false;
  bool _showFingerprintButton = false;

  late final AnimationController _entryController;
  late final AnimationController _pulseController;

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

    _loadFingerprintVisibility();
  }

  Future<void> _loadFingerprintVisibility() async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        const Duration(seconds: 5),
      );

      // Default to true if not set yet
      final enabled = prefs.getBool("fingerprint_enabled") ?? true;

      if (!enabled) {
        if (!mounted) return;
        setState(() {
          _showFingerprintButton = false;
        });
        return;
      }

      final canCheck = await auth.canCheckBiometrics.timeout(
        const Duration(seconds: 5),
        onTimeout: () => false,
      );

      final supported = await auth.isDeviceSupported().timeout(
        const Duration(seconds: 5),
        onTimeout: () => false,
      );

      if (!mounted) return;
      setState(() {
        _showFingerprintButton = canCheck && supported;
      });
    } catch (e) {
      debugPrint("Fingerprint visibility check error: $e");
      if (!mounted) return;
      setState(() {
        _showFingerprintButton = false;
      });
    }
  }

  @override
  void dispose() {
    pinController.dispose();
    pinFocusNode.dispose();
    _entryController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> verifyPin() async {
    // Prevent double-taps / overlapping calls
    if (isLoading) return;

    String enteredPin = pinController.text.trim();

    if (enteredPin.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter your PIN")),
      );
      return;
    }

    if (enteredPin.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("PIN must be 4 digits")),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      String savedPin = await PinStorage.getPin().timeout(
        const Duration(seconds: 5),
      ) ??
          "";

      if (enteredPin == savedPin) {
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
        return;
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Incorrect PIN")),
      );

      pinController.clear();
    } catch (e) {
      debugPrint("verifyPin error: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Something went wrong. Please try again."),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> authenticateWithBiometrics() async {
    // Prevent double-taps / overlapping calls
    if (isAuthenticating) return;

    setState(() {
      isAuthenticating = true;
    });

    try {
      bool canCheck = await auth.canCheckBiometrics.timeout(
        const Duration(seconds: 5),
        onTimeout: () => false,
      );

      bool supported = await auth.isDeviceSupported().timeout(
        const Duration(seconds: 5),
        onTimeout: () => false,
      );

      if (!canCheck || !supported) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Biometric authentication not available"),
          ),
        );
        return;
      }

      bool authenticated = await auth.authenticate(
        localizedReason: "Authenticate to unlock Planify",
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (authenticated) {
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      debugPrint("Biometric error: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Biometric authentication failed")),
      );
    } finally {
      if (mounted) {
        setState(() {
          isAuthenticating = false;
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

  // Logo with glow + pulse ring
  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, _) {
        final p = _pulseController.value;

        return SizedBox(
          width: 150,
          height: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Pulse ring
              Container(
                width: 100 + 40 * p,
                height: 100 + 40 * p,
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

              // Soft glow
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceYellow.withOpacity(0.8),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 30,
                      spreadRadius: 3,
                    ),
                  ],
                ),
              ),

              Image.asset(
                "assets/images/app_logo.png",
                height: 90,
                width: 90,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 90,
                  height: 90,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceYellow,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    size: 44,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screenWidth = media.size.width;
    final screenHeight = media.size.height;

    final horizontalPadding =
    (screenWidth * 0.06).clamp(16.0, 24.0).toDouble();

    return Scaffold(
      resizeToAvoidBottomInset: true,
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
            top: -screenHeight * 0.08,
            left: -screenWidth * 0.20,
            child: _softCircle(
              (screenWidth * 0.55).clamp(180.0, 300.0),
              0.35,
            ),
          ),
          Positioned(
            bottom: -screenHeight * 0.06,
            right: -screenWidth * 0.22,
            child: _softCircle(
              (screenWidth * 0.60).clamp(200.0, 320.0),
              0.28,
            ),
          ),

          // Small accent dots
          Positioned(
            top: screenHeight * 0.14,
            right: screenWidth * 0.08,
            child: _accentDot(12, 0.35),
          ),
          Positioned(
            top: screenHeight * 0.42,
            left: screenWidth * 0.06,
            child: _accentDot(10, 0.40),
          ),
          Positioned(
            bottom: screenHeight * 0.16,
            right: screenWidth * 0.07,
            child: _accentDot(14, 0.30),
          ),

          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 450),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: 20,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _reveal(
                        begin: 0.0,
                        end: 0.35,
                        offset: const Offset(0, -0.25),
                        child: _buildLogo(),
                      ),
                      const SizedBox(height: 12),
                      _reveal(
                        begin: 0.15,
                        end: 0.5,
                        child: ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [
                              AppColors.primaryDark,
                              AppColors.primary,
                            ],
                          ).createShader(bounds),
                          child: const Text(
                            "Welcome Back 👋",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _reveal(
                        begin: 0.25,
                        end: 0.6,
                        child: const Text(
                          "Enter your PIN to unlock Planify",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),

                      // Card: PIN field + buttons
                      _reveal(
                        begin: 0.4,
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
                                AppColors.surfaceYellow.withOpacity(0.5),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color:
                              AppColors.borderYellow.withOpacity(0.9),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.shadow.withOpacity(0.22),
                                blurRadius: 34,
                                offset: const Offset(0, 16),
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
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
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
                                        controller: pinController,
                                        focusNode: pinFocusNode,
                                        autofocus: false,
                                        keyboardType:
                                        TextInputType.number,
                                        obscureText: true,
                                        maxLength: 4,
                                        textAlign: TextAlign.center,
                                        cursorColor:
                                        AppColors.primaryDark,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 8,
                                          color: AppColors.textPrimary,
                                        ),
                                        decoration: InputDecoration(
                                          counterText: "",
                                          isDense: true,
                                          hintText: "Enter PIN",
                                          hintStyle: const TextStyle(
                                            color: AppColors.textLight,
                                            letterSpacing: 1,
                                            fontSize: 15,
                                          ),
                                          prefixIcon: Padding(
                                            padding:
                                            const EdgeInsets.all(8),
                                            child: Container(
                                              width: 28,
                                              height: 28,
                                              decoration:
                                              const BoxDecoration(
                                                color: AppColors
                                                    .surfaceYellow,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.lock_outline,
                                                size: 16,
                                                color: AppColors
                                                    .primaryDark,
                                              ),
                                            ),
                                          ),
                                          // Keeps the PIN text centered
                                          suffixIcon:
                                          const SizedBox(width: 44),
                                          filled: true,
                                          fillColor: AppColors.surface,
                                          contentPadding:
                                          const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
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
                                              color: AppColors.primary,
                                              width: 2,
                                            ),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                            BorderRadius.circular(16),
                                            borderSide: BorderSide.none,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 20),

                                    // Unlock button (gradient)
                                    Container(
                                      width: double.infinity,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        borderRadius:
                                        BorderRadius.circular(16),
                                        gradient: isLoading
                                            ? null
                                            : const LinearGradient(
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                          colors: [
                                            AppColors.primary,
                                            AppColors.primaryDark,
                                          ],
                                        ),
                                        color: isLoading
                                            ? AppColors.buttonDisabled
                                            : null,
                                        boxShadow: isLoading
                                            ? null
                                            : [
                                          BoxShadow(
                                            color: AppColors.primary
                                                .withOpacity(0.45),
                                            blurRadius: 18,
                                            offset:
                                            const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: ElevatedButton(
                                        onPressed:
                                        isLoading ? null : verifyPin,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                          Colors.transparent,
                                          disabledBackgroundColor:
                                          Colors.transparent,
                                          shadowColor:
                                          Colors.transparent,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(16),
                                          ),
                                        ),
                                        child: isLoading
                                            ? const SizedBox(
                                          height: 22,
                                          width: 22,
                                          child:
                                          CircularProgressIndicator(
                                            color:
                                            AppColors.textPrimary,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                            : const Row(
                                          mainAxisAlignment:
                                          MainAxisAlignment
                                              .center,
                                          children: [
                                            Icon(
                                              Icons.lock_open_rounded,
                                              size: 20,
                                              color: AppColors
                                                  .buttonText,
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              "Unlock",
                                              style: TextStyle(
                                                fontSize: 18,
                                                color: AppColors
                                                    .buttonText,
                                                fontWeight:
                                                FontWeight.bold,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    if (_showFingerprintButton) ...[
                                      const SizedBox(height: 18),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Container(
                                              height: 1,
                                              color: AppColors
                                                  .borderYellow
                                                  .withOpacity(0.7),
                                            ),
                                          ),
                                          const Padding(
                                            padding:
                                            EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            child: Text(
                                              "or",
                                              style: TextStyle(
                                                color: AppColors
                                                    .textSecondary,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Container(
                                              height: 1,
                                              color: AppColors
                                                  .borderYellow
                                                  .withOpacity(0.7),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 18),
                                      OutlinedButton.icon(
                                        onPressed: isAuthenticating
                                            ? null
                                            : authenticateWithBiometrics,
                                        icon: isAuthenticating
                                            ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child:
                                          CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color:
                                            AppColors.primaryDark,
                                          ),
                                        )
                                            : const Icon(
                                          Icons.fingerprint,
                                          color:
                                          AppColors.primaryDark,
                                        ),
                                        label: const Text(
                                          "Unlock with Fingerprint",
                                          style: TextStyle(
                                            color:
                                            AppColors.textPrimary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        style:
                                        OutlinedButton.styleFrom(
                                          backgroundColor: AppColors
                                              .surface
                                              .withOpacity(0.8),
                                          minimumSize: const Size(
                                            double.infinity,
                                            50,
                                          ),
                                          side: const BorderSide(
                                            color:
                                            AppColors.borderYellow,
                                            width: 1.4,
                                          ),
                                          shape:
                                          RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(16),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Small security hint chip
                      _reveal(
                        begin: 0.6,
                        end: 1.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceYellow
                                .withOpacity(0.7),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color:
                              AppColors.borderYellow.withOpacity(0.7),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                size: 16,
                                color: AppColors.primaryDark,
                              ),
                              SizedBox(width: 6),
                              Text(
                                "Protected by your PIN",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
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
}