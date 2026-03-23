import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/controllers/parent_controller.dart';
import 'package:parental_control_app/services/auth_service.dart';
import 'package:flutter/services.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/widgets/modern_button.dart';
import 'package:parental_control_app/views/parent/usage_stats_view.dart';
import 'package:parental_control_app/views/parent/installed_apps_view.dart';
import 'package:parental_control_app/views/parent/screen_time_view.dart';
import 'package:parental_control_app/views/parent/location_view.dart';
import 'package:parental_control_app/views/parent/screen_mirror_view.dart';

import 'package:parental_control_app/views/parent/analytics_view.dart';
import 'package:parental_control_app/views/parent/link_child_view.dart';
import 'package:parental_control_app/views/parent/call_logs_view.dart';
import 'package:parental_control_app/views/parent/sms_logs_view.dart';
import 'package:parental_control_app/controllers/child_selector_controller.dart';
import 'package:parental_control_app/views/parent/parent_settings_view.dart';
import 'package:parental_control_app/controllers/parent_alerts_controller.dart';
import 'package:parental_control_app/views/parent/alerts_view.dart';

class ParentHome extends StatelessWidget {
  const ParentHome({super.key});

  @override
  Widget build(BuildContext context) {
    final ParentController controller = Get.find<ParentController>();
    final ChildSelectorController childSelector =
        Get.find<ChildSelectorController>();

    return AnimatedBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            'Parent Dashboard',
            style: TextStyle(color: AppTheme.textPrimary),
          ),
          centerTitle: true,
          actions: <Widget>[
            // Notification Badge
            Stack(
              children: [
                IconButton(
                  tooltip: 'Alerts',
                  icon: const Icon(
                    Icons.notifications_outlined,
                    color: AppTheme.textPrimary,
                  ),
                  onPressed: () => Get.to(() => const AlertsView()),
                ),
                GetX<ParentAlertsController>(
                  builder: (controller) {
                    if (controller.unreadCount == 0) {
                      return const SizedBox.shrink();
                    }
                    return Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppTheme.error,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '${controller.unreadCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings, color: AppTheme.textPrimary),
              onPressed: () => Get.to(() => const ParentSettingsView()),
            ),
            IconButton(
              tooltip: 'Logout',
              icon: const Icon(
                Icons.logout_rounded,
                color: AppTheme.textPrimary,
              ),
              onPressed: () async {
                await Get.put<AuthService>(AuthService()).signOut();
                Get.offAllNamed('/login');
              },
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Obx(() {
            return RefreshIndicator(
              onRefresh: () async {
                await childSelector.refresh();
              },
              color: AppTheme.primaryPurple,
              backgroundColor: AppTheme.cardBg,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Welcome Section
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: AppTheme.glowShadow,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Welcome Back',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Monitor and protect your children',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.family_restroom_rounded,
                            color: Colors.white,
                            size: 48,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Active Alerts Banner
                    GetX<ParentAlertsController>(
                      builder: (alertsController) {
                        if (alertsController.activeAlerts.isEmpty) {
                          return const SizedBox.shrink();
                        }

                        // Prioritize SOS alerts
                        final sosAlerts =
                            alertsController.activeAlerts
                                .where(
                                  (a) =>
                                      a['type'] == 'SOS' && a['read'] != true,
                                )
                                .toList();

                        if (sosAlerts.isEmpty) return const SizedBox.shrink();

                        // Group by child
                        final uniqueChildIds =
                            sosAlerts.map((a) => a['childId']).toSet();
                        final isMultipleChildren = uniqueChildIds.length > 1;

                        String title;
                        String subtitle;

                        if (isMultipleChildren) {
                          title = 'SOS from multiple children!';
                          subtitle =
                              '${sosAlerts.length} emergency alerts received';
                        } else {
                          final childName =
                              sosAlerts.first['childName'] ?? 'Child';
                          title = 'SOS from $childName!';
                          subtitle = 'Emergency alert received';
                        }

                        return GestureDetector(
                          onTap: () => Get.to(() => const AlertsView()),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.error,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.error.withOpacity(0.4),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.warning_rounded,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        subtitle,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    // Link Child Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => Get.to(() => const LinkChildView()),
                        icon: const Icon(Icons.add_link_rounded),
                        label: const Text('Link a Child Device'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentOrange,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Child Selector
                    Obx(() {
                      if (childSelector.children.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppTheme.cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppTheme.accentOrange.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: const [
                              Icon(
                                Icons.info_outline,
                                color: AppTheme.accentOrange,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'No children linked yet. Use the button above to link a child device.',
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.05),
                          ),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Monitoring',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            DropdownButton<String>(
                              value: childSelector.selectedChildUid,
                              isExpanded: true,
                              dropdownColor: AppTheme.cardBg,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              underline: Container(),
                              icon: const Icon(
                                Icons.arrow_drop_down,
                                color: AppTheme.primaryPurple,
                              ),
                              items:
                                  childSelector.children.map((child) {
                                    return DropdownMenuItem<String>(
                                      value: child.uid,
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 16,
                                            backgroundColor: AppTheme
                                                .primaryPurple
                                                .withOpacity(0.2),
                                            child: Text(
                                              child.name.isNotEmpty
                                                  ? child.name[0].toUpperCase()
                                                  : '?',
                                              style: const TextStyle(
                                                color: AppTheme.primaryPurple,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  child.name,
                                                  style: const TextStyle(
                                                    color: AppTheme.textPrimary,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                Text(
                                                  child.statusText,
                                                  style: TextStyle(
                                                    color:
                                                        child.isRecentlyActive
                                                            ? AppTheme.success
                                                            : AppTheme
                                                                .textMuted,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  childSelector.selectChild(value);
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    }),

                    const SizedBox(height: 32),

                    // Actions
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: _ActionCard(
                            title: 'View Children',
                            icon: Icons.people_alt_rounded,
                            color: AppTheme.primaryPurple,
                            onTap: () => Get.toNamed('/parent/children'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionCard(
                            title: 'App Usage',
                            icon: Icons.bar_chart_rounded,
                            color: AppTheme.accentOrange,
                            onTap: () => Get.to(() => const UsageStatsView()),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _ActionCard(
                            title: 'Installed Apps',
                            icon: Icons.apps_rounded,
                            color: AppTheme.accentPink,
                            onTap:
                                () => Get.to(() => const InstalledAppsView()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionCard(
                            title: 'Screen Time',
                            icon: Icons.timer_rounded,
                            color: AppTheme.primaryBlue,
                            onTap: () => Get.to(() => const ScreenTimeView()),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _ActionCard(
                            title: 'Location',
                            icon: Icons.location_on_rounded,
                            color: AppTheme.success,
                            onTap: () => Get.to(() => const LocationView()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionCard(
                            title: 'Live Screen',
                            icon: Icons.screen_share_rounded,
                            color: AppTheme.primaryPurple,
                            onTap: () {
                              if (childSelector.selectedChildUid != null) {
                                Get.to(
                                  () => ScreenMirrorView(
                                    childId: childSelector.selectedChildUid!,
                                  ),
                                );
                              } else {
                                Get.snackbar(
                                  'Error',
                                  'Please select a child first',
                                  backgroundColor: AppTheme.error,
                                  colorText: Colors.white,
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _ActionCard(
                            title: 'Analytics',
                            icon: Icons.bar_chart_rounded,
                            color: AppTheme.accentOrange,
                            onTap: () => Get.to(() => const AnalyticsView()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionCard(
                            title: 'Call Logs',
                            icon: Icons.phone_rounded,
                            color: AppTheme.primaryPurple,
                            onTap: () => Get.to(() => const CallLogsView()),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _ActionCard(
                            title: 'SMS Logs',
                            icon: Icons.sms_rounded,
                            color: AppTheme.accentPink,
                            onTap: () => Get.to(() => const SmsLogsView()),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    if (controller.error.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.error.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: AppTheme.error,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                controller.error.value,
                                style: const TextStyle(color: AppTheme.error),
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (controller.inviteCode.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 24),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBg,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.05),
                          ),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Invite Code Generated',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    controller.inviteCode.value,
                                    style: const TextStyle(
                                      color: AppTheme.primaryPurple,
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Copy Code',
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    color: AppTheme.textPrimary,
                                  ),
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(
                                        text: controller.inviteCode.value,
                                      ),
                                    );
                                    Get.snackbar(
                                      'Copied',
                                      'Invite code copied to clipboard',
                                      snackPosition: SnackPosition.BOTTOM,
                                      backgroundColor: AppTheme.cardBg,
                                      colorText: AppTheme.textPrimary,
                                      margin: const EdgeInsets.all(16),
                                      borderRadius: 16,
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Enter this code on the child\'s device to link accounts.',
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _ActionCard({
    required this.title,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
