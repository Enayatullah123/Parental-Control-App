import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionsView extends StatelessWidget {
  const PermissionsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Setup Required')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Grant Permissions',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Please grant the following permissions to enable monitoring.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 32),
          _PermissionTile(
            icon: Icons.sms,
            title: 'SMS Access',
            description: 'Monitor text messages',
            onTap: () => Permission.sms.request(),
          ),
          _PermissionTile(
            icon: Icons.phone,
            title: 'Phone Access',
            description: 'Monitor call logs',
            onTap: () => Permission.phone.request(),
          ),
          _PermissionTile(
            icon: Icons.location_on,
            title: 'Location Access',
            description: 'Track device location',
            onTap: () => Permission.locationAlways.request(),
          ),
          _PermissionTile(
            icon: Icons.apps,
            title: 'Usage Access',
            description: 'Monitor app usage',
            onTap: () async {
              // This requires manual navigation to settings
              Get.snackbar(
                'Action Required',
                'Please enable Usage Access in Settings',
              );
            },
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => Get.offAllNamed('/child/monitoring'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text('Continue', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.primaryPurple.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppTheme.primaryPurple),
        ),
        title: Text(title, style: AppTheme.darkTheme.textTheme.titleMedium),
        subtitle: Text(description),
        trailing: IconButton(
          icon: const Icon(Icons.settings, color: AppTheme.primaryBlue),
          onPressed: onTap,
        ),
      ),
    );
  }
}
