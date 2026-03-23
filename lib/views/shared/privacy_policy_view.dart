import 'package:flutter/material.dart';
import 'package:parental_control_app/theme/app_theme.dart';

class PrivacyPolicyView extends StatelessWidget {
  const PrivacyPolicyView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          Text(
            'Privacy Policy',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          SizedBox(height: 16),
          Text(
            'Last updated: November 2025',
            style: TextStyle(color: AppTheme.textMuted),
          ),
          SizedBox(height: 24),
          _Section(
            title: '1. Information We Collect',
            content:
                'We collect the following information when you use our app:\n\n'
                '• SMS and call logs (for monitoring purposes)\n'
                '• Location data\n'
                '• App usage statistics\n'
                '• Device information',
          ),
          _Section(
            title: '2. How We Use Your Information',
            content:
                'We use collected information solely for parental monitoring purposes. '
                'Data is encrypted and stored securely in Firebase.',
          ),
          _Section(
            title: '3. Data Sharing',
            content:
                'We do not share, sell, or distribute your personal information to third parties. '
                'Data is only accessible by authorized parent accounts.',
          ),
          _Section(
            title: '4. Data Security',
            content:
                'We implement industry-standard security measures to protect your data, '
                'including encryption and secure authentication.',
          ),
          _Section(
            title: '5. Your Rights',
            content:
                'You have the right to:\n\n'
                '• Access your data\n'
                '• Request data deletion\n'
                '• Withdraw consent at any time',
          ),
          _Section(
            title: '6. Contact Us',
            content:
                'For privacy concerns, contact us at: support@parentalcontrolapp.com',
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String content;

  const _Section({required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          content,
          style: const TextStyle(color: AppTheme.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
