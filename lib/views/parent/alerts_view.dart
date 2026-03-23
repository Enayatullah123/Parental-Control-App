import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/controllers/parent_alerts_controller.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AlertsView extends GetView<ParentAlertsController> {
  const AlertsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          'Alerts',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppTheme.textPrimary,
          ),
          onPressed: () => Get.back(),
        ),
      ),
      body: Obx(() {
        if (controller.activeAlerts.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.notifications_off_outlined,
                  size: 64,
                  color: AppTheme.textMuted.withOpacity(0.5),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No alerts yet',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 18),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.activeAlerts.length,
          itemBuilder: (context, index) {
            final alert = controller.activeAlerts[index];
            final isRead = alert['read'] == true;
            final isSos = alert['type'] == 'SOS';
            final timestamp =
                alert['timestamp'] is Timestamp
                    ? (alert['timestamp'] as Timestamp).toDate()
                    : DateTime.fromMillisecondsSinceEpoch(
                      alert['timestamp'] as int? ?? 0,
                    );

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color:
                    isRead ? AppTheme.cardBg.withOpacity(0.5) : AppTheme.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color:
                      isSos
                          ? AppTheme.error.withOpacity(isRead ? 0.3 : 1.0)
                          : Colors.white.withOpacity(0.05),
                  width: isSos && !isRead ? 2 : 1,
                ),
                boxShadow: isRead ? [] : AppTheme.cardShadow,
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _getAlertColor(alert['type']).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getAlertIcon(alert['type']),
                    color: _getAlertColor(alert['type']),
                  ),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        alert['title'] ?? 'Alert',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight:
                              isRead ? FontWeight.normal : FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (!isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryPurple,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      alert['body'] ?? '',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 14,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          alert['childName'] ?? 'Unknown Child',
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatTime(timestamp),
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                onTap: () {
                  if (!isRead) {
                    controller.markAsRead(alert['id'], alert['childId']);
                  }
                  // TODO: Navigate to details if needed
                },
              ),
            );
          },
        );
      }),
    );
  }

  Color _getAlertColor(String? type) {
    switch (type) {
      case 'SOS':
        return AppTheme.error;
      case 'blocked_app':
        return AppTheme.accentOrange;
      case 'geofence':
        return AppTheme.primaryBlue;
      default:
        return AppTheme.primaryPurple;
    }
  }

  IconData _getAlertIcon(String? type) {
    switch (type) {
      case 'SOS':
        return Icons.warning_rounded;
      case 'blocked_app':
        return Icons.block_rounded;
      case 'geofence':
        return Icons.location_on_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${time.day}/${time.month} ${time.hour}:${time.minute.toString().padLeft(2, '0')}';
    }
  }
}
