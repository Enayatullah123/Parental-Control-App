import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/controllers/monitoring_controller.dart';
import 'package:parental_control_app/services/auth_service.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/widgets/sos_button.dart';

class ChildHome extends StatelessWidget {
  const ChildHome({super.key});

  @override
  Widget build(BuildContext context) {
    final MonitoringController controller = Get.find<MonitoringController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitoring Active'),
        backgroundColor: AppTheme.primaryPurple,
        actions: [
          Obx(
            () => IconButton(
              icon:
                  controller.monitoring.value
                      ? const Icon(Icons.sync, color: Colors.white)
                      : const Icon(Icons.sync_disabled, color: Colors.white70),
              onPressed:
                  controller.monitoring.value
                      ? () => controller.syncNow()
                      : null,
              tooltip: 'Sync Now',
            ),
          ),

          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded, color: AppTheme.textPrimary),
            onPressed: () async {
              await Get.put<AuthService>(AuthService()).signOut();
              Get.offAllNamed('/login');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // Main Status Indicator
              Obx(() {
                final isMonitoring = controller.monitoring.value;
                return Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    gradient:
                        isMonitoring
                            ? AppTheme.accentGradient
                            : LinearGradient(
                              colors: [
                                Colors.grey.shade400,
                                Colors.grey.shade600,
                              ],
                            ),
                    shape: BoxShape.circle,
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Icon(
                    isMonitoring ? Icons.shield_rounded : Icons.shield_outlined,
                    size: 80,
                    color: Colors.white,
                  ),
                );
              }),

              const SizedBox(height: 24),

              // Status Text
              Obx(() {
                final isMonitoring = controller.monitoring.value;
                return Column(
                  children: [
                    Text(
                      isMonitoring
                          ? 'You are protected'
                          : 'Monitoring Inactive',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isMonitoring
                          ? 'Monitoring is active. Your parent can see your activity.'
                          : 'Monitoring is not active. Start monitoring to begin protection.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                );
              }),

              const SizedBox(height: 32),

              // Service Status Cards
              Obx(() {
                if (!controller.monitoring.value) {
                  return const SizedBox.shrink();
                }

                return Column(
                  children: [
                    _buildStatusCard(
                      icon: Icons.access_time,
                      title: 'Data Sync Status',
                      status: controller.lastSyncStatus.value,
                      color: AppTheme.success,
                    ),
                    const SizedBox(height: 12),
                    _buildStatusCard(
                      icon: Icons.location_on,
                      title: 'Location Tracking',
                      status: 'Active',
                      color: AppTheme.primaryBlue,
                    ),
                    const SizedBox(height: 12),
                    _buildStatusCard(
                      icon: Icons.apps,
                      title: 'App Monitoring',
                      status: 'Running',
                      color: AppTheme.primaryPurple,
                    ),
                  ],
                );
              }),

              const SizedBox(height: 32),

              // Permissions Status
              Obx(() {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      controller.monitoring.value
                          ? Icons.check_circle
                          : Icons.warning,
                      color:
                          controller.monitoring.value
                              ? AppTheme.success
                              : AppTheme.warning,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      controller.monitoring.value
                          ? 'All services running'
                          : 'Services stopped',
                      style: TextStyle(
                        color:
                            controller.monitoring.value
                                ? AppTheme.success
                                : AppTheme.warning,
                      ),
                    ),
                  ],
                );
              }),

              const SizedBox(height: 48),

              // SOS Button
              const SosButton(),
              const SizedBox(height: 16),
              const Text(
                'Long press for emergency',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard({
    required IconData icon,
    required String title,
    required String status,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.check_circle, color: color, size: 20),
        ],
      ),
    );
  }
}
