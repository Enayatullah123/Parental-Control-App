import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RemoteCommandsView extends StatelessWidget {
  const RemoteCommandsView({super.key});

  Future<void> _sendCommand(String command) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // In a real app, this would target a specific child ID.
    // For MVP, we'll just log it or simulate sending to the first child.

    try {
      // Example: Add command to a 'commands' collection that the child listens to
      // or send via FCM (Cloud Functions would trigger FCM).

      Get.snackbar(
        'Command Sent',
        'Sending $command...',
        snackPosition: SnackPosition.BOTTOM,
      );

      // Simulate success
      await Future.delayed(const Duration(seconds: 1));
      Get.snackbar(
        'Success',
        '$command command executed successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppTheme.success.withOpacity(0.1),
        colorText: AppTheme.success,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to send command',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Remote Commands')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _CommandTile(
            title: 'Lock Device',
            subtitle: 'Instantly lock the child\'s screen',
            icon: Icons.lock_rounded,
            color: AppTheme.error,
            onTap: () => _sendCommand('LOCK_DEVICE'),
          ),
          _CommandTile(
            title: 'Unlock Device',
            subtitle: 'Remove the lock screen',
            icon: Icons.lock_open_rounded,
            color: AppTheme.success,
            onTap: () => _sendCommand('UNLOCK_DEVICE'),
          ),
          _CommandTile(
            title: 'Sound Alarm',
            subtitle: 'Play a loud sound to find device',
            icon: Icons.notifications_active_rounded,
            color: AppTheme.accentOrange,
            onTap: () => _sendCommand('SOUND_ALARM'),
          ),
          _CommandTile(
            title: 'Send Message',
            subtitle: 'Display a popup message',
            icon: Icons.message_rounded,
            color: AppTheme.primaryBlue,
            onTap: () {
              // Show dialog to enter message
              Get.defaultDialog(
                title: 'Send Message',
                content: const TextField(
                  decoration: InputDecoration(hintText: 'Enter message'),
                ),
                textConfirm: 'Send',
                onConfirm: () {
                  Get.back();
                  _sendCommand('SEND_MESSAGE');
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CommandTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CommandTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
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
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(title, style: AppTheme.darkTheme.textTheme.titleMedium),
        subtitle: Text(subtitle, style: AppTheme.darkTheme.textTheme.bodySmall),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16,
          color: AppTheme.textMuted,
        ),
        onTap: onTap,
      ),
    );
  }
}
