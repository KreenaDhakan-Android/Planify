
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:planify/core/constants/app_colors.dart';
import 'package:planify/database_helper/DatabaseHelper.dart';
import 'package:planify/screens/pin/create_pin_screen.dart';
import 'package:planify/screens/terms_conditions_screen/terms_conditions_screen.dart';
import 'package:planify/screens/privacy_policy_screen/privacy_policy_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onProfileUpdated;

  const ProfileScreen({super.key, this.onProfileUpdated});

  @override
  State<ProfileScreen> createState() => ProfileScreenState();
}

class ProfileScreenState extends State<ProfileScreen> {
  static const _fingerprintPrefKey = "fingerprint_enabled";

  final LocalAuthentication _localAuth = LocalAuthentication();

  String userName = "Your Name";
  String? profileImagePath;

  int tasksDone = 0;
  double onTimePercent = 0;

  bool notificationsEnabled = true;
  bool fingerprintEnabled = true;

  bool loading = true;

  // Check whether the user has already created a PIN.
  bool hasPin = false;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    _loadFingerprintPref();
    _loadPinStatus();
  }

  // Public so HomeScreen can trigger a refresh.
  Future<void> reload() async {
    await _loadProfileData();
    await _loadFingerprintPref();
    await _loadPinStatus();
  }

  Future<void> _loadPinStatus() async {
    final pinExists = await PinStorage.hasPin();

    if (!mounted) return;

    setState(() {
      hasPin = pinExists;
    });
  }

  // Open Create PIN screen for users who skipped PIN creation.
  Future<void> _createPin() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (pinContext) => CreatePinScreen(
          onDone: () {
            Navigator.pop(pinContext);
          },
          onSkip: () {
            Navigator.pop(pinContext);
          },
        ),
      ),
    );

    if (!mounted) return;

    await _loadPinStatus();
  }

  Future<void> _loadProfileData() async {
    final name = await DatabaseHelper.instance.getUserName();
    final imagePath = await DatabaseHelper.instance.getProfileImage();
    final completedCount =
    await DatabaseHelper.instance.getCompletedTaskCount();
    final onTime = await DatabaseHelper.instance.getOnTimePercentage();

    if (!mounted) return;

    setState(() {
      userName = name ?? "Your Name";
      profileImagePath = imagePath;
      tasksDone = completedCount;
      onTimePercent = onTime;
      loading = false;
    });
  }

  Future<void> _loadFingerprintPref() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      fingerprintEnabled = prefs.getBool(_fingerprintPrefKey) ?? true;
    });
  }

  Future<void> _setFingerprintPref(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_fingerprintPrefKey, value);
  }

  Future<void> _onFingerprintToggle(bool val) async {
    if (val) {
      final canCheck = await _localAuth.canCheckBiometrics;
      final supported = await _localAuth.isDeviceSupported();

      if (!canCheck || !supported) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Biometric authentication isn't available on this device",
            ),
          ),
        );
        return;
      }
    }

    setState(() => fingerprintEnabled = val);
    await _setFingerprintPref(val);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          val ? "Fingerprint unlock enabled" : "Fingerprint unlock disabled",
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Modal to choose between Camera and Gallery.
  Future<void> _showImageSourcePicker() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choose Profile Photo',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt,
                  color: AppColors.primaryDark,
                ),
                title: const Text('Take Photo with Camera'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library,
                  color: AppColors.primaryDark,
                ),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source != null) {
      _pickProfileImage(source);
    }
  }

  Future<void> _pickProfileImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source);

    if (picked == null) return;

    await DatabaseHelper.instance.saveProfileImage(picked.path);

    if (!mounted) return;

    setState(() {
      profileImagePath = picked.path;
    });

    widget.onProfileUpdated?.call();
  }

  Future<void> _editName() async {
    final controller = TextEditingController(text: userName);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          "Edit name",
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: "Enter your name",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              "Cancel",
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.buttonPrimary,
              elevation: 0,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text(
              "Save",
              style: TextStyle(color: AppColors.buttonText),
            ),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      await DatabaseHelper.instance.saveUserName(result);

      if (!mounted) return;

      setState(() => userName = result);

      widget.onProfileUpdated?.call();
    }
  }

  // ---------- Change PIN flow ----------

  Future<void> _changePin() async {
    final currentPin = await _promptForPin(
      title: "Enter current PIN",
      hint: "Current PIN",
    );

    if (currentPin == null) return;

    final savedPin = await PinStorage.getPin() ?? "";

    if (currentPin != savedPin) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Incorrect current PIN")),
      );
      return;
    }

    final newPin = await _promptForPin(
      title: "Enter new PIN",
      hint: "New PIN",
    );

    if (newPin == null) return;

    if (newPin.length != 4) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("PIN must be 4 digits")),
      );
      return;
    }

    final confirmPin = await _promptForPin(
      title: "Confirm new PIN",
      hint: "Re-enter new PIN",
    );

    if (confirmPin == null) return;

    if (newPin != confirmPin) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("PINs do not match")),
      );
      return;
    }

    await PinStorage.savePin(newPin);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("PIN updated successfully")),
    );
  }

  Future<String?> _promptForPin({
    required String title,
    required String hint,
  }) async {
    final controller = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          title,
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            hintText: hint,
            counterText: "",
            filled: true,
            fillColor: AppColors.background,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borderYellow),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 2,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              "Cancel",
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.buttonPrimary,
              elevation: 0,
            ),
            onPressed: () {
              final value = controller.text.trim();

              if (value.length != 4) return;

              Navigator.pop(dialogContext, value);
            },
            child: const Text(
              "Continue",
              style: TextStyle(color: AppColors.buttonText),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screenWidth = media.size.width;
    final screenHeight = media.size.height;

    final horizontalPadding =
    (screenWidth * 0.04).clamp(16.0, 24.0).toDouble();

    return Container(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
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
            top: -screenHeight * 0.05,
            right: -screenWidth * 0.18,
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
            bottom: -screenHeight * 0.05,
            left: -screenWidth * 0.2,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceYellow.withOpacity(0.35),
              ),
            ),
          ),

          loading
              ? const Center(
            child: CircularProgressIndicator(
              color: AppColors.primaryDark,
            ),
          )
              : Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      "Profile",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildAvatarSection(),
                    const SizedBox(height: 20),
                    _buildStatsRow(),
                    const SizedBox(height: 22),
                    _buildSectionLabel("Account and security"),
                    _buildCard([
                      _buildTile(
                        icon: Icons.lock_outline,
                        label: hasPin ? "Change PIN" : "Create PIN",
                        onTap: hasPin ? _changePin : _createPin,
                      ),
                      _buildDivider(),
                      _buildToggleTile(
                        icon: Icons.fingerprint,
                        label: "Fingerprint unlock",
                        value: fingerprintEnabled,
                        onChanged: _onFingerprintToggle,
                      ),
                    ]),
                    const SizedBox(height: 18),
                    _buildSectionLabel("Preferences"),
                    _buildCard([
                      _buildToggleTile(
                        icon: Icons.notifications_outlined,
                        label: "Notifications",
                        value: notificationsEnabled,
                        onChanged: (val) {
                          setState(() => notificationsEnabled = val);
                        },
                      ),
                    ]),
                    const SizedBox(height: 18),
                    _buildSectionLabel("Terms and Privacy"),
                    _buildCard([
                      _buildTile(
                        icon: Icons.description_outlined,
                        label: "Terms and Conditions",
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  TermsConditionsScreen(),
                            ),
                          );
                        },
                      ),
                      _buildDivider(),
                      _buildTile(
                        icon: Icons.privacy_tip_outlined,
                        label: "Privacy Policy",
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  PrivacyPolicyScreen(),
                            ),
                          );
                        },
                      ),
                    ]),
                    const SizedBox(height: 18),
                    _buildSectionLabel("Support"),
                    _buildCard([
                      _buildTile(
                        icon: Icons.info_outline,
                        label: "About Planify",
                        trailingText: "v1.0.0",
                        onTap: () {},
                      ),
                    ]),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarSection() {
    return Column(
      children: [
        GestureDetector(
          onTap: _showImageSourcePicker,
          child: Stack(
            children: [
              // Gradient ring + glow
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primary,
                      AppColors.primaryDark,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.45),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.background,
                  ),
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfaceYellow,
                    ),
                    child: profileImagePath != null
                        ? ClipOval(
                      child: Image.file(
                        File(profileImagePath!),
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Center(
                              child: Text(
                                _initials(userName),
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                      ),
                    )
                        : Center(
                      child: Text(
                        _initials(userName),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 2,
                right: 2,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primary,
                        AppColors.primaryDark,
                      ],
                    ),
                    border: Border.all(
                      color: AppColors.background,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.5),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    size: 14,
                    color: AppColors.buttonText,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: _editName,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface.withOpacity(0.9),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: AppColors.borderYellow.withOpacity(0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow.withOpacity(0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    userName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceYellow,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.edit,
                    size: 12,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return "?";
    if (parts.length == 1) return parts.first[0].toUpperCase();

    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            Icons.task_alt_rounded,
            "$tasksDone",
            "Tasks done",
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard(
            Icons.timer_outlined,
            "${onTimePercent.toStringAsFixed(0)}%",
            "On time",
          ),
        ),
      ],
    );
  }

  Widget _statCard(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surface,
            AppColors.surfaceYellow.withOpacity(0.5),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.borderYellow.withOpacity(0.7),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.2),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark,
                ],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.45),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, size: 18, color: AppColors.buttonText),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 14,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark,
                ],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surface,
            AppColors.surfaceYellow.withOpacity(0.3),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.borderYellow.withOpacity(0.7),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return const Divider(
      height: 0.5,
      thickness: 0.5,
      indent: 16,
      endIndent: 16,
      color: AppColors.divider,
    );
  }

  // Rounded yellow square holding a tile icon
  Widget _tileIcon(IconData icon) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: AppColors.surfaceYellow,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 18, color: AppColors.primaryDark),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String label,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            _tileIcon(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (trailingText != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceYellow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  trailingText,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            else
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textSecondary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleTile({
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _tileIcon(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.surface,
            activeTrackColor: AppColors.primaryDark,
            inactiveThumbColor: AppColors.surface,
            inactiveTrackColor: AppColors.border,
          ),
        ],
      ),
    );
  }
}
