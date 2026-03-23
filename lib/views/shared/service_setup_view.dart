import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/services/foreground_service_channel.dart';

class ServiceSetupView extends StatelessWidget {
  const ServiceSetupView({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Get.put(ForegroundServiceChannel());

    return Scaffold(
      appBar: AppBar(title: const Text('Service Setup')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.settings_applications,
              size: 64,
              color: AppTheme.primaryPurple,
            ),
            const SizedBox(height: 24),
            const Text(
              'Enable Monitoring Services',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Two services are required for full monitoring capability:',
              style: TextStyle(color: AppTheme.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 32),
            _ServiceCard(
              title: 'Background Monitoring',
              description: 'Keeps the app running to collect data',
              icon: Icons.cloud_sync,
              status: 'Running',
              onTap: () async {
                await service.startMonitoringService();
                Get.snackbar('Success', 'Monitoring service started');
              },
            ),
            const SizedBox(height: 16),
            _ServiceCard(
              title: 'App Blocking',
              description: 'Enforces blocked apps and screen time limits',
              icon: Icons.block,
              status: 'Not Configured',
              onTap: () async {
                await service.openAccessibilitySettings();
                Get.dialog(
                  AlertDialog(
                    title: const Text('Enable Accessibility'),
                    content: const Text(
                      'Please find "Parental Control" in the list and enable it. '
                      'This allows the app to block restricted apps.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Get.back(),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
              },
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final String status;
  final VoidCallback onTap;

  const _ServiceCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.primaryPurple.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppTheme.primaryPurple),
        ),
        title: Text(title, style: AppTheme.darkTheme.textTheme.titleMedium),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(description),
            const SizedBox(height: 8),
            Text(
              status,
              style: TextStyle(
                color:
                    status.contains('Running')
                        ? AppTheme.success
                        : AppTheme.accentOrange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        isThreeLine: true,
        trailing: IconButton(
          icon: const Icon(Icons.settings, color: AppTheme.primaryBlue),
          onPressed: onTap,
        ),
      ),
    );
  }
}
