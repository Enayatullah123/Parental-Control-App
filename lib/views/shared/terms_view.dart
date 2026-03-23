import 'package:flutter/material.dart';
import 'package:parental_control_app/theme/app_theme.dart';

class TermsView extends StatelessWidget {
  const TermsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms & Conditions')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          Text(
            'Terms & Conditions',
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
            title: '1. Acceptance of Terms',
            content:
                'By using this app, you agree to these terms and conditions. '
                'If you do not agree, please discontinue use immediately.',
          ),
          _Section(
            title: '2. Age Requirements',
            content:
                'This app is designed for parents monitoring their minor children. '
                'Children must have parental consent to use this app.',
          ),
          _Section(
            title: '3. Permitted Use',
            content:
                'This app should only be used for legitimate parental monitoring. '
                'Any misuse, including unauthorized monitoring of adults, is strictly prohibited.',
          ),
          _Section(
            title: '4. Service Availability',
            content:
                'We strive to provide continuous service but do not guarantee 100% uptime. '
                'The service may be interrupted for maintenance or technical issues.',
          ),
          _Section(
            title: '5. Liability',
            content:
                'We are not liable for any damages arising from the use of this app. '
                'Use at your own risk.',
          ),
          _Section(
            title: '6. Changes to Terms',
            content:
                'We reserve the right to modify these terms at any time. '
                'Continued use after changes constitutes acceptance.',
          ),
          _Section(
            title: '7. Governing Law',
            content:
                'These terms are governed by applicable local laws and regulations.',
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
