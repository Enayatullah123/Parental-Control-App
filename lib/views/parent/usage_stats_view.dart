import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/models/app_usage_model.dart';
import 'package:parental_control_app/controllers/child_selector_controller.dart';
import 'package:parental_control_app/services/child_data_service.dart';

class UsageStatsView extends StatelessWidget {
  const UsageStatsView({super.key});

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
            child != null ? '${child.name}\'s App Usage' : 'App Usage',
          );
        }),
      ),
      body: Obx(() {
        final selectedChild = childSelector.selectedChild.value;

        // No child selected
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

        // Stream child's usage data from Firestore
        return StreamBuilder<List<AppUsageModel>>(
          stream: childDataService.streamAppUsage(selectedChild.uid),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 64,
                      color: AppTheme.error,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Error loading data',
                      style: AppTheme.darkTheme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      style: const TextStyle(color: AppTheme.textMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            final usageStats = snapshot.data ?? [];

            if (usageStats.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.bar_chart_outlined,
                      size: 64,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No usage data available',
                      style: AppTheme.darkTheme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Data will appear once ${selectedChild.name} uses apps',
                      style: const TextStyle(color: AppTheme.textMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            // Sort by usage time descending
            final sortedStats = List<AppUsageModel>.from(usageStats)
              ..sort((a, b) => b.usageTime.compareTo(a.usageTime));

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: sortedStats.length,
              itemBuilder: (context, index) {
                final stat = sortedStats[index];
                final duration = Duration(seconds: stat.usageTime.toInt());
                final hours = duration.inHours;
                final minutes = duration.inMinutes.remainder(60);

                return Card(
                  color: Colors.white10,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.primaryBlue.withOpacity(0.2),
                      child: Text(
                        stat.appName.isNotEmpty
                            ? stat.appName[0].toUpperCase()
                            : '?',
                        style: const TextStyle(color: AppTheme.primaryBlue),
                      ),
                    ),
                    title: Text(
                      stat.appName,
                      style: AppTheme.darkTheme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      stat.packageName,
                      style: AppTheme.darkTheme.textTheme.bodySmall,
                    ),
                    trailing: Text(
                      '${hours}h ${minutes}m',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.accentOrange,
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      }),
    );
  }
}
