
import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Terms and Conditions',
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
                _buildHeader(
                  Icons.description_outlined,
                  'Terms and Conditions',
                  'Please read these terms carefully before using Planify.',
                ),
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
                  '1. Acceptance of Terms',
                  'By accessing or using Planify, you agree to these Terms '
                      'and Conditions. If you do not agree with these terms, '
                      'please discontinue using the application.',
                ),

                _buildSection(
                  '2. About Planify',
                  'Planify is a task management and productivity application '
                      'designed to help you organize tasks, monitor completed '
                      'work, and manage your daily activities. Features may '
                      'change or be updated as the application develops.',
                ),

                _buildSection(
                  '3. Eligibility and Account Information',
                  'You should provide accurate information when setting up '
                      'your profile. You are responsible for keeping your '
                      'device and any access credentials secure. Do not '
                      'impersonate another person or provide information '
                      'that you are not authorized to use.',
                ),

                _buildSection(
                  '4. PIN and Fingerprint Security',
                  'You are responsible for protecting your app PIN and '
                      'device. Fingerprint authentication depends on your '
                      'device capabilities and settings. You should not '
                      'share your PIN with others. If you believe your '
                      'access credentials have been compromised, take '
                      'appropriate steps to secure your device and app.',
                ),

                _buildSection(
                  '5. Acceptable Use',
                  'You agree not to:\n'
                      '• Use Planify for unlawful activities.\n'
                      '• Attempt to damage, disrupt, or gain unauthorized '
                      'access to the application.\n'
                      '• Interfere with the security or normal operation '
                      'of the application.\n'
                      '• Use the application to store or distribute '
                      'content that violates another person’s rights.',
                ),

                _buildSection(
                  '6. Tasks and Productivity Statistics',
                  'Planify helps you record tasks and review productivity '
                      'statistics. Task completion counts and on-time '
                      'percentages depend on the information recorded and '
                      'the application’s calculation methods. These '
                      'statistics are intended for personal organization '
                      'and should not be treated as guaranteed measures '
                      'of performance.',
                ),

                _buildSection(
                  '7. Your Data and Content',
                  'You are responsible for the accuracy of the tasks, '
                      'profile details, photos, and other information you '
                      'enter. You should keep backups of important '
                      'information where possible. Data may be lost if '
                      'you uninstall the app, clear its storage, change '
                      'devices, or encounter a device failure, depending '
                      'on how that data is stored.',
                ),

                _buildSection(
                  '8. Notifications',
                  'If notification features are available, you may control '
                      'their settings through the application or your '
                      'device settings. Notifications may not always be '
                      'delivered because of device restrictions, '
                      'permissions, or operating system settings.',
                ),

                _buildSection(
                  '9. Availability and Updates',
                  'We aim to keep Planify useful and functional, but we '
                      'cannot guarantee uninterrupted operation or that '
                      'every feature will always be available. Updates, '
                      'maintenance, device compatibility, or technical '
                      'issues may affect availability.',
                ),

                _buildSection(
                  '10. Intellectual Property',
                  'The Planify application, including its original design, '
                      'branding, and software, may be protected by '
                      'applicable intellectual property laws. You may '
                      'use the application for its intended purpose, but '
                      'you must not copy, redistribute, or commercially '
                      'exploit protected materials without appropriate '
                      'authorization.',
                ),

                _buildSection(
                  '11. Disclaimer',
                  'Planify is provided as a productivity tool. To the '
                      'extent permitted by applicable law, we do not '
                      'guarantee that the application will be error-free, '
                      'that stored information will always be available, '
                      'or that using the application will produce a '
                      'particular productivity outcome.',
                ),

                _buildSection(
                  '12. Limitation of Liability',
                  'To the extent permitted by applicable law, Planify and '
                      'its operators are not responsible for indirect or '
                      'consequential losses arising from the use of the '
                      'application. Nothing in these terms excludes or '
                      'limits liability where such exclusion or limitation '
                      'is prohibited by law.',
                ),

                _buildSection(
                  '13. Changes to These Terms',
                  'These terms may be revised when the application or its '
                      'features change. The updated version should include '
                      'a revised date. Continued use after changes take '
                      'effect may indicate acceptance where permitted '
                      'by applicable law.',
                ),

                _buildSection(
                  '14. Governing Law',
                  'These terms are subject to applicable laws. Any '
                      'governing law or dispute resolution provisions '
                      'should be finalized according to the jurisdiction '
                      'in which the application is operated and the '
                      'mandatory rights of its users.',
                ),

                _buildSection(
                  '15. Contact and Support',
                  'For questions about these terms, please use the '
                      'official support or contact channel provided by '
                      'the Planify app publisher, when available.',
                ),

                const SizedBox(height: 12),
                _buildFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
      IconData icon,
      String title,
      String subtitle,
      ) {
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
            child: Icon(
              icon,
              size: 28,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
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

  Widget _buildFooter() {
    return Center(
      child: Column(
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 24,
            color: AppColors.primaryDark,
          ),
          const SizedBox(height: 8),
          const Text(
            'Thank you for using Planify',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
