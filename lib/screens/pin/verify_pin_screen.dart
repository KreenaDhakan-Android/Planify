import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  // FIX: getAvailableBiometrics() can return an empty list on some Android
  // devices/versions even when a fingerprint is enrolled, so it must not be
  // the only condition that decides whether the button is shown.
  Future<List<BiometricType>> _safeGetAvailableBiometrics() async {
    try {
      return await auth.getAvailableBiometrics();
    } catch (e) {
      debugPrint("getAvailableBiometrics error: $e");
      return <BiometricType>[];
    }
  }

  Future<void> _loadFingerprintVisibility() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool("fingerprint_enabled") ?? true;

      if (!enabled) {
        if (!mounted) return;
        setState(() => _showFingerprintButton = false);
        return;
      }

      final supported = await auth.isDeviceSupported();
      final canCheck = await auth.canCheckBiometrics;
      final availableBiometrics = await _safeGetAvailableBiometrics();

      debugPrint("Device supported: $supported");
      debugPrint("Can check biometrics: $canCheck");
      debugPrint("Available biometrics: $availableBiometrics");

      // FIX: show the button if the device can check biometrics OR reports
      // an enrolled biometric (previously both were required).
      final hasBiometric = availableBiometrics.isNotEmpty;

      if (!mounted) return;

      setState(() {
        _showFingerprintButton = supported && (canCheck || hasBiometric);
      });
    } catch (e) {
      debugPrint("Fingerprint visibility error: $e");

      if (!mounted) return;
      setState(() => _showFingerprintButton = false);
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
    if (isLoading || isAuthenticating) return;

    final enteredPin = pinController.text.trim();

    if (enteredPin.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please enter your PIN")));
      return;
    }

    if (enteredPin.length != 4) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("PIN must be 4 digits")));
      return;
    }

    setState(() => isLoading = true);

    try {
      final savedPin = await PinStorage.getPin() ?? "";

      if (enteredPin == savedPin && savedPin.isNotEmpty) {
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
        return;
      }

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Incorrect PIN")));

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
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> authenticateWithBiometrics() async {
    if (isAuthenticating || isLoading) return;

    setState(() => isAuthenticating = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool("fingerprint_enabled") ?? true;

      if (!enabled) {
        if (!mounted) return;

        setState(() => _showFingerprintButton = false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Fingerprint unlock is disabled in settings"),
          ),
        );
        return;
      }

      final supported = await auth.isDeviceSupported();

      if (!supported) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Your device does not support biometric authentication.",
            ),
          ),
        );
        return;
      }

      final canCheck = await auth.canCheckBiometrics;
      final availableBiometrics = await _safeGetAvailableBiometrics();

      // Accept any biometric type reported by the device.
      final hasBiometric = availableBiometrics.isNotEmpty;

      debugPrint("Biometrics available: $availableBiometrics");
      debugPrint("Can check biometrics: $canCheck");
      debugPrint("Biometric enrolled: $hasBiometric");

      // FIX: only block when BOTH checks say nothing is available. If one of
      // them is unreliable on this device, let authenticate() decide and
      // report the real error (e.g. NotEnrolled) via PlatformException.
      if (!canCheck && !hasBiometric) {
        if (!mounted) return;

        setState(() => _showFingerprintButton = false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "No enrolled fingerprint was detected. Add a fingerprint "
                  "in your phone settings and try again.",
            ),
          ),
        );
        return;
      }

      final authenticated = await auth.authenticate(
        localizedReason: "Use your fingerprint to unlock Planify",
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      if (!mounted) return;

      if (authenticated) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Fingerprint not recognized. Please try again."),
          ),
        );
      }
    } on PlatformException catch (e) {
      debugPrint("Biometric platform error code: ${e.code}");
      debugPrint("Biometric platform error message: ${e.message}");
      debugPrint("Biometric platform error details: ${e.details}");

      if (!mounted) return;

      final errorCode = e.code.toLowerCase();
      String message;

      if (errorCode.contains("notenrolled") ||
          errorCode.contains("not_enrolled")) {
        message = "Please enroll a fingerprint in your phone settings.";
      } else if (errorCode.contains("lockout") ||
          errorCode.contains("lockedout")) {
        message =
        "Fingerprint is temporarily locked. Try again later or use your PIN.";
      } else if (errorCode.contains("passcodenotset") ||
          errorCode.contains("notenoughsecurity")) {
        message =
        "Set up a screen lock on your phone before using fingerprint unlock.";
      } else if (errorCode.contains("nohardware") ||
          errorCode.contains("notavailable")) {
        message = "Fingerprint authentication is unavailable on this device.";
      } else if (errorCode.contains("auth_in_progress") ||
          errorCode.contains("already_running")) {
        message = "Authentication is already in progress. Please wait.";
      } else if (errorCode.contains("usercanceled") ||
          errorCode.contains("systemcanceled") ||
          errorCode.contains("canceled")) {
        message = "Authentication cancelled.";
      } else {
        message =
        "Fingerprint authentication failed. Check your device settings "
            "or use your PIN.";
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      debugPrint("Unexpected biometric error: $e");

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Fingerprint authentication failed. Please use your PIN.",
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isAuthenticating = false);
      }
    }
  }

  Widget _reveal({
    required double begin,
    required double end,
    required Widget child,
    Offset offset = const Offset(0, 0.15),
  }) {
    final curved = _entryController.drive(
      CurveTween(curve: Interval(begin, end, curve: Curves.easeOutCubic)),
    );

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: curved.drive(Tween<Offset>(begin: offset, end: Offset.zero)),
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
              Container(
                width: 100 + 40 * p,
                height: 100 + 40 * p,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceYellow.withOpacity(0.55 * (1 - p)),
                  border: Border.all(
                    color: AppColors.borderYellow.withOpacity(0.6 * (1 - p)),
                    width: 1.5,
                  ),
                ),
              ),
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

    final horizontalPadding = (screenWidth * 0.06).clamp(16.0, 24.0).toDouble();

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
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
          Positioned(
            top: -screenHeight * 0.08,
            left: -screenWidth * 0.20,
            child: _softCircle((screenWidth * 0.55).clamp(180.0, 300.0), 0.35),
          ),
          Positioned(
            bottom: -screenHeight * 0.06,
            right: -screenWidth * 0.22,
            child: _softCircle((screenWidth * 0.60).clamp(200.0, 320.0), 0.28),
          ),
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
                            colors: [AppColors.primaryDark, AppColors.primary],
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
                              color: AppColors.borderYellow.withOpacity(0.9),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.shadow.withOpacity(0.22),
                                blurRadius: 34,
                                offset: const Offset(0, 16),
                              ),
                              BoxShadow(
                                color: AppColors.surfaceYellow.withOpacity(0.6),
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
                                    color: AppColors.primary.withOpacity(0.10),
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
                                    color: AppColors.surfaceYellow.withOpacity(
                                      0.7,
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.shadow.withOpacity(
                                              0.10,
                                            ),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: TextField(
                                        controller: pinController,
                                        focusNode: pinFocusNode,
                                        autofocus: false,
                                        keyboardType: TextInputType.number,
                                        obscureText: true,
                                        maxLength: 4,
                                        textAlign: TextAlign.center,
                                        cursorColor: AppColors.primaryDark,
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
                                            padding: const EdgeInsets.all(8),
                                            child: Container(
                                              width: 28,
                                              height: 28,
                                              decoration: const BoxDecoration(
                                                color: AppColors.surfaceYellow,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.lock_outline,
                                                size: 16,
                                                color: AppColors.primaryDark,
                                              ),
                                            ),
                                          ),
                                          suffixIcon: const SizedBox(width: 44),
                                          filled: true,
                                          fillColor: AppColors.surface,
                                          contentPadding:
                                          const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            borderSide: const BorderSide(
                                              color: AppColors.borderYellow,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            borderSide: const BorderSide(
                                              color: AppColors.primary,
                                              width: 2,
                                            ),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            borderSide: BorderSide.none,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Container(
                                      width: double.infinity,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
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
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: ElevatedButton(
                                        onPressed: isLoading || isAuthenticating
                                            ? null
                                            : verifyPin,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          disabledBackgroundColor:
                                          Colors.transparent,
                                          shadowColor: Colors.transparent,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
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
                                          MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.lock_open_rounded,
                                              size: 20,
                                              color: AppColors.buttonText,
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              "Unlock",
                                              style: TextStyle(
                                                fontSize: 18,
                                                color:
                                                AppColors.buttonText,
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
                                              color: AppColors.borderYellow
                                                  .withOpacity(0.7),
                                            ),
                                          ),
                                          const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            child: Text(
                                              "or",
                                              style: TextStyle(
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Container(
                                              height: 1,
                                              color: AppColors.borderYellow
                                                  .withOpacity(0.7),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 18),
                                      OutlinedButton.icon(
                                        onPressed: isAuthenticating || isLoading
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
                                          color: AppColors.primaryDark,
                                        ),
                                        label: const Text(
                                          "Unlock with Fingerprint",
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: AppColors.surface
                                              .withOpacity(0.8),
                                          minimumSize: const Size(
                                            double.infinity,
                                            50,
                                          ),
                                          side: const BorderSide(
                                            color: AppColors.borderYellow,
                                            width: 1.4,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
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
                      _reveal(
                        begin: 0.6,
                        end: 1.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceYellow.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: AppColors.borderYellow.withOpacity(0.7),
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