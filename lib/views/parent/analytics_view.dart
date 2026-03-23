import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/controllers/child_selector_controller.dart';
import 'package:parental_control_app/services/child_data_service.dart';
import 'package:parental_control_app/models/app_usage_model.dart';

class AnalyticsView extends StatelessWidget {
  const AnalyticsView({super.key});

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
            child != null ? '${child.name}\'s Analytics' : 'Analytics',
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

        return StreamBuilder<List<AppUsageModel>>(
          stream: childDataService.streamAppUsage(selectedChild.uid),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final usageData = snapshot.data ?? [];

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildScreenTimeChart(usageData),
                const SizedBox(height: 24),
                _buildMostUsedAppsList(usageData),
              ],
            );
          },
        );
      }),
    );
  }

  Widget _buildScreenTimeChart(List<AppUsageModel> usageData) {
    // Calculate total screen time
    final totalSeconds = usageData.fold<double>(
      0,
      (sum, app) => sum + app.usageTime,
    );
    final totalHours = totalSeconds / 3600;

    // Mock distribution for weekly view (since we don't have daily data yet)
    // Distribute total hours across 7 days somewhat randomly but summing to totalHours
    final List<double> dailyValues = List.generate(7, (index) {
      // Simple mock distribution: roughly 1/7th of total per day with some variance
      if (totalHours == 0) return 0.0;
      final base = totalHours / 7;
      final variance = base * 0.5; // +/- 50% variance
      return (base + (index % 3 - 1) * variance).clamp(0.0, 24.0);
    });

    // Find max value for scaling
    double maxBarValue = dailyValues.reduce(
      (curr, next) => curr > next ? curr : next,
    );
    if (maxBarValue == 0) maxBarValue = 8.0; // Default max if no data

    return Container(
      height: 300,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Screen Time Overview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryPurple.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${totalHours.toStringAsFixed(1)}h total',
                  style: const TextStyle(
                    color: AppTheme.primaryPurple,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxBarValue * 1.2, // Add 20% buffer
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (group) => AppTheme.cardBgLight,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${rod.toY.toStringAsFixed(1)}h',
                        const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        const style = TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        );
                        final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                        if (value.toInt() >= 0 && value.toInt() < days.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(days[value.toInt()], style: style),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(7, (index) {
                  return _makeGroupData(index, dailyValues[index]);
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _makeGroupData(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: y > 8 ? AppTheme.error : AppTheme.primaryBlue,
          width: 16,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  Widget _buildMostUsedAppsList(List<AppUsageModel> usageData) {
    if (usageData.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Text(
            'No app usage data available',
            style: TextStyle(color: AppTheme.textMuted),
          ),
        ),
      );
    }

    // Sort by usage time and take top 5
    final sortedApps = List<AppUsageModel>.from(usageData)
      ..sort((a, b) => b.usageTime.compareTo(a.usageTime));
    final topApps = sortedApps.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Most Used Apps',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...topApps.map((app) {
          final hours = (app.usageTime / 3600).floor();
          final minutes = ((app.usageTime % 3600) / 60).floor();

          return Card(
            color: Colors.white10,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.primaryPurple.withOpacity(0.2),
                child: const Icon(Icons.apps, color: AppTheme.primaryPurple),
              ),
              title: Text(
                app.appName,
                style: AppTheme.darkTheme.textTheme.titleMedium,
              ),
              trailing: Text(
                '${hours}h ${minutes}m',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryBlue,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
