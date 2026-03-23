import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/models/installed_app_model.dart';
import 'package:parental_control_app/controllers/child_selector_controller.dart';
import 'package:parental_control_app/services/child_data_service.dart';

class InstalledAppsView extends StatelessWidget {
  const InstalledAppsView({super.key});

  @override
  Widget build(BuildContext context) {
    final ChildSelectorController childSelector =
        Get.find<ChildSelectorController>();
    final ChildDataService childDataService = Get.find<ChildDataService>();

    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final child = childSelector.selectedChild.value;
          return Text(
            child != null
                ? '${child.name}\'s Installed Apps'
                : 'Installed Apps',
          );
        }),
      ),
      body: Obx(() {
        final selectedChild = childSelector.selectedChild.value;

        if (selectedChild == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.person_off_outlined,
                  size: 64,
                  color: AppTheme.textMuted,
                ),
                const SizedBox(height: 16),
                Text(
                  'No child selected',
                  style: AppTheme.darkTheme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Select a child from the parent dashboard',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ],
            ),
          );
        }

        return StreamBuilder<List<String>>(
          stream: childDataService.streamBlockedApps(selectedChild.uid),
          builder: (context, blockedSnapshot) {
            if (blockedSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final blockedPackageNames = blockedSnapshot.data ?? [];

            return StreamBuilder<List<InstalledAppModel>>(
              stream: childDataService.streamInstalledApps(selectedChild.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: const TextStyle(color: AppTheme.error),
                    ),
                  );
                }

                final rawApps = snapshot.data ?? [];

                if (rawApps.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.apps_outlined,
                          size: 64,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No apps found',
                          style: AppTheme.darkTheme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Apps will appear once ${selectedChild.name}\'s device syncs',
                          style: const TextStyle(color: AppTheme.textMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                // Merge blocked status
                final apps =
                    rawApps.map((app) {
                      return InstalledAppModel(
                        appName: app.appName,
                        packageName: app.packageName,
                        icon: app.icon,
                        isBlocked: blockedPackageNames.contains(
                          app.packageName,
                        ),
                      );
                    }).toList();

                // Separate blocked and allowed apps
                final blockedApps = apps.where((app) => app.isBlocked).toList();
                final allowedApps =
                    apps.where((app) => !app.isBlocked).toList();

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Stats Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: AppTheme.glowShadow,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatItem(
                            icon: Icons.apps,
                            label: 'Total Apps',
                            value: apps.length.toString(),
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: Colors.white.withOpacity(0.3),
                          ),
                          _StatItem(
                            icon: Icons.block,
                            label: 'Blocked',
                            value: blockedApps.length.toString(),
                            valueColor: AppTheme.error,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Blocked Apps Section
                    if (blockedApps.isNotEmpty) ...[
                      const Text(
                        'Blocked Apps',
                        style: TextStyle(
                          color: AppTheme.error,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...blockedApps.map(
                        (app) => _AppCard(
                          app: app,
                          childUid: selectedChild.uid,
                          childDataService: childDataService,
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Allowed Apps Section
                    const Text(
                      'Allowed Apps',
                      style: TextStyle(
                        color: AppTheme.success,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (allowedApps.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: Text(
                            'All apps are blocked',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        ),
                      )
                    else
                      ...allowedApps.map(
                        (app) => _AppCard(
                          app: app,
                          childUid: selectedChild.uid,
                          childDataService: childDataService,
                        ),
                      ),
                  ],
                );
              },
            );
          },
        );
      }),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}

class _AppCard extends StatelessWidget {
  final InstalledAppModel app;
  final String childUid;
  final ChildDataService childDataService;

  const _AppCard({
    required this.app,
    required this.childUid,
    required this.childDataService,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white10,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: (app.isBlocked ? AppTheme.error : AppTheme.success)
              .withOpacity(0.2),
          child: Icon(
            app.isBlocked ? Icons.block : Icons.check_circle,
            color: app.isBlocked ? AppTheme.error : AppTheme.success,
          ),
        ),
        title: Text(
          app.appName,
          style: AppTheme.darkTheme.textTheme.titleMedium,
        ),
        subtitle: Text(
          app.packageName,
          style: AppTheme.darkTheme.textTheme.bodySmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Switch(
          value: !app.isBlocked, // Switch shows "allowed" state
          onChanged: (value) async {
            // Get current blocked apps list
            final blockedApps =
                await childDataService.streamBlockedApps(childUid).first;

            List<String> updatedBlockedApps;
            if (value) {
              // Allow app - remove from blocked list
              updatedBlockedApps =
                  blockedApps.where((pkg) => pkg != app.packageName).toList();
            } else {
              // Block app - add to blocked list
              updatedBlockedApps = [...blockedApps, app.packageName];
            }

            // Update in Firestore
            await childDataService.updateBlockedApps(
              childUid,
              updatedBlockedApps,
            );

            Get.snackbar(
              value ? 'App Allowed' : 'App Blocked',
              '${app.appName} has been ${value ? "allowed" : "blocked"}',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: AppTheme.cardBg,
              colorText: AppTheme.textPrimary,
              margin: const EdgeInsets.all(16),
              borderRadius: 16,
            );
          },
          activeThumbColor: AppTheme.success,
          inactiveThumbColor: AppTheme.error,
        ),
      ),
    );
  }
}
