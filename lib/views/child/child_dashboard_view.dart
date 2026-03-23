import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/controllers/monitoring_controller.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/widgets/sos_button.dart';
import 'package:parental_control_app/routes.dart';
import 'package:parental_control_app/views/child/blocked_apps_view.dart';

class ChildDashboardView extends StatelessWidget {
  const ChildDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final MonitoringController controller = Get.find<MonitoringController>();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A1A2E), // Deep dark blue
              Color(0xFF16213E), // Slightly lighter
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(controller),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatusCard(controller),
                      const SizedBox(height: 24),
                      const Text(
                        'Quick Actions',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildActionGrid(context, controller),
                      const SizedBox(height: 24),
                      const Text(
                        'Emergency',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Center(child: SosButton()),
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Long press to send SOS alert',
                          style: TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(MonitoringController controller) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Child Mode',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Obx(
                () => Text(
                  controller.monitoring.value ? 'Protected' : 'Not Protected',
                  style: TextStyle(
                    color:
                        controller.monitoring.value
                            ? AppTheme.success
                            : AppTheme.error,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(MonitoringController controller) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.glowShadow,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Device Status',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Obx(
                () => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        controller.monitoring.value
                            ? Icons.check_circle
                            : Icons.warning,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        controller.monitoring.value ? 'Active' : 'Inactive',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Obx(
                () => _buildStatItem(
                  icon: Icons.timer,
                  value: controller.appUsageService.formattedTotalScreenTime,
                  label: 'Screen Time',
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withOpacity(0.3),
              ),
              Obx(
                () => GestureDetector(
                  onTap: () => Get.to(() => const BlockedAppsView()),
                  child: _buildStatItem(
                    icon: Icons.block,
                    value:
                        '${controller.appBlockingService.blockedAppsCount.value}',
                    label: 'Blocked Apps',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildActionGrid(
    BuildContext context,
    MonitoringController controller,
  ) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildActionCard(
          icon: Icons.sync,
          title: 'Sync Now',
          subtitle: 'Update settings',
          color: AppTheme.primaryBlue,
          onTap: () => controller.syncNow(),
        ),
        _buildActionCard(
          icon: Icons.security,
          title: 'Permissions',
          subtitle: 'Check status',
          color: AppTheme.primaryPurple,
          onTap: () => Get.toNamed(Routes.childPermissions),
        ),
        Obx(
          () => _buildActionCard(
            icon: Icons.block,
            title: 'Blocked Apps',
            subtitle:
                '${controller.appBlockingService.blockedAppsCount.value} restricted',
            color: AppTheme.error,
            onTap: () => Get.to(() => const BlockedAppsView()),
          ),
        ),
        _buildActionCard(
          icon: Icons.screen_share_rounded,
          title: 'Share Screen',
          subtitle: 'Live Stream',
          color: AppTheme.accentOrange,
          onTap: () => Get.toNamed('/share/child'),
          // onTap: () async {
          //   final ScreenShareService screenShareService = Get.put(
          //     ScreenShareService(),
          //   );
          //   if (screenShareService.isSharing.value) {
          //     await screenShareService.stopScreenShare();
          //     Get.snackbar(
          //       'Screen Share',
          //       'Screen sharing stopped',
          //       backgroundColor: AppTheme.success,
          //       colorText: Colors.white,
          //     );
          //   } else {
          //     await screenShareService.startScreenShare();
          //     Get.snackbar(
          //       'Screen Share',
          //       'Screen sharing started',
          //       backgroundColor: AppTheme.success,
          //       colorText: Colors.white,
          //     );
          //   }
          // },
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF242444),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
