
import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Privacy Policy',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.background,
              AppColors.surfaceYellow.withOpacity(0.35),
            ],
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 12),
                const Text(
                  'Last updated: 29 October 2026',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),

                _buildSection(
                  '1. Introduction',
                  'Your privacy matters. This Privacy Policy explains '
                      'the types of information that Planify may handle, '
                      'how that information may be used, and the choices '
                      'available to you when using the application.',
                ),

                _buildSection(
                  '2. Information You Provide',
                  'Depending on the features you use, Planify may handle '
                      'the following information:\n'
                      '• Profile information, such as your name.\n'
                      '• Your profile photo, if you choose one.\n'
                      '• Tasks, completion status, and task-related dates.\n'
                      '• App preferences and security settings.\n'
                      '• Other information you choose to enter into the app.',
                ),

                _buildSection(
                  '3. How Information Is Stored',
                  'Information may be stored locally on your device using '
                      'the app database and device preferences. The exact '
                      'storage location depends on the feature. This '
                      'policy does not mean that all information is '
                      'backed up or synchronized online. If future '
                      'versions introduce accounts, cloud storage, or '
                      'other online services, their data handling '
                      'practices should be explained here before use.',
                ),

                _buildSection(
                  '4. Profile Photos',
                  'If you choose to take or select a profile photo, '
                      'Planify uses the image picker to let you select '
                      'an image from your camera or gallery. The selected '
                      'image path may be stored so the app can display '
                      'your photo again. Camera and photo access depend '
                      'on the permissions and behavior of your device.',
                ),

                _buildSection(
                  '5. PIN and Fingerprint Authentication',
                  'Planify provides a PIN feature and an optional '
                      'fingerprint unlock setting. The app may store '
                      'security-related settings on your device. '
                      'Fingerprint authentication is handled through '
                      'the device authentication system; Planify does '
                      'not need to collect your fingerprint image or '
                      'biometric template. Keep your device secure and '
                      'do not share your PIN.',
                ),

                _buildSection(
                  '6. How Information Is Used',
                  'Information handled by Planify may be used to:\n'
                      '• Display your profile and saved preferences.\n'
                      '• Create and manage your tasks.\n'
                      '• Calculate task completion statistics.\n'
                      '• Support app access and security features.\n'
                      '• Maintain and improve the application.',
                ),

                _buildSection(
                  '7. Notifications',
                  'The app includes a notification preference. Changing '
                      'this preference in the current interface may '
                      'change the displayed setting; actual notification '
                      'delivery also depends on how notifications are '
                      'implemented, your device permissions, and '
                      'operating system settings.',
                ),

                _buildSection(
                  '8. Sharing of Information',
                  'Information may be accessible to people who can '
                      'access your device or its app data. This policy '
                      'does not establish that information is transmitted '
                      'to a server or shared with third parties. If '
                      'Planify uses analytics, advertising, cloud '
                      'services, or other third-party integrations, '
                      'those providers and their data practices should '
                      'be disclosed accurately in this section.',
                ),

                _buildSection(
                  '9. Permissions',
                  'Certain features may request device permissions, '
                      'such as camera or photo access. You can review '
                      'or change available permissions through your '
                      'device settings. Denying a permission may prevent '
                      'the related feature from working.',
                ),

                _buildSection(
                  '10. Data Security',
                  'Reasonable steps should be taken to protect '
                      'information handled by the application. However, '
                      'no method of electronic storage or transmission '
                      'is completely secure. Use a strong device lock, '
                      'keep your app and operating system updated, and '
                      'avoid sharing sensitive information unnecessarily.',
                ),

                _buildSection(
                  '11. Data Retention and Deletion',
                  'Information may remain on your device until you '
                      'delete it through an available app feature or '
                      'remove the app data. Uninstalling Planify or '
                      'clearing app storage may remove locally stored '
                      'information. Data stored or backed up elsewhere, '
                      'if any, may require a separate deletion process.',
                ),

                _buildSection(
                  '12. Children’s Privacy',
                  'Planify is intended to be used in accordance with '
                      'applicable age requirements and privacy laws. '
                      'If the application is made available to children, '
                      'additional safeguards and any legally required '
                      'parental consent procedures should be implemented.',
                ),

                _buildSection(
                  '13. Your Choices and Rights',
                  'Depending on applicable law, you may have rights to '
                      'access, correct, delete, or request information '
                      'about your personal data. You can also manage '
                      'available device permissions and app settings. '
                      'The process for exercising these rights should '
                      'be provided through the app publisher’s official '
                      'contact channel.',
                ),

                _buildSection(
                  '14. Changes to This Policy',
                  'This Privacy Policy may be updated when the app, '
                      'its features, or applicable requirements change. '
                      'The updated policy should include its revision '
                      'date. Significant changes should be communicated '
                      'where required by applicable law.',
                ),

                _buildSection(
                  '15. Contact Us',
                  'For privacy questions or requests concerning your '
                      'information, contact the Planify app publisher '
                      'through its official support channel, when '
                      'available. Add a verified support email or '
                      'website here before publishing the application.',
                ),

                const SizedBox(height: 12),
                Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: 30,
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Your privacy is important to us.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.borderYellow.withOpacity(0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.12),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.surfaceYellow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.privacy_tip_outlined,
              size: 28,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Privacy Policy',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Learn how Planify handles your information and helps '
                'you manage your privacy.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.borderYellow.withOpacity(0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withOpacity(0.07),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            content,
            style: const TextStyle(
              fontSize: 13,
              height: 1.7,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
