import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/controllers/child_selector_controller.dart';
import 'package:parental_control_app/services/child_data_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ScreenTimeView extends StatefulWidget {
  const ScreenTimeView({super.key});

  @override
  State<ScreenTimeView> createState() => _ScreenTimeViewState();
}

class _ScreenTimeViewState extends State<ScreenTimeView> {
  final _dailyLimitController = TextEditingController();
  bool _isUpdating = false;

  @override
  void dispose() {
    _dailyLimitController.dispose();
    super.dispose();
  }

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
            child != null ? '${child.name}\'s Screen Time' : 'Screen Time',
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

        return StreamBuilder<DocumentSnapshot>(
          stream:
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(selectedChild.uid)
                  .collection('restrictions')
                  .doc('screenTime')
                  .snapshots(),
          builder: (context, snapshot) {
            final data = snapshot.data?.data() as Map<String, dynamic>?;
            final dailyLimitMinutes = data?['dailyLimitMinutes'] as int? ?? 0;

            // Update controller if we have data
            if (dailyLimitMinutes > 0 && _dailyLimitController.text.isEmpty) {
              _dailyLimitController.text = dailyLimitMinutes.toString();
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Current Usage Card
                  StreamBuilder(
                    stream: childDataService.streamAppUsage(selectedChild.uid),
                    builder: (context, usageSnapshot) {
                      final usageData = usageSnapshot.data ?? [];
                      final totalSeconds = usageData.fold<double>(
                        0,
                        (sum, app) => sum + app.usageTime,
                      );
                      final totalMinutes = (totalSeconds / 60).floor();
                      final hours = totalMinutes ~/ 60;
                      final minutes = totalMinutes % 60;

                      final isOverLimit =
                          dailyLimitMinutes > 0 &&
                          totalMinutes > dailyLimitMinutes;

                      return Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient:
                              isOverLimit
                                  ? LinearGradient(
                                    colors: [
                                      AppTheme.error,
                                      AppTheme.error.withOpacity(0.8),
                                    ],
                                  )
                                  : AppTheme.primaryGradient,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: AppTheme.glowShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isOverLimit
                                      ? Icons.warning_rounded
                                      : Icons.timer_rounded,
                                  color: Colors.white,
                                  size: 32,
                                ),
                                const SizedBox(width: 12),
                                const Text(
                                  'Today\'s Screen Time',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '${hours}h ${minutes}m',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 48,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (dailyLimitMinutes > 0) ...[
                              const SizedBox(height: 8),
                              Text(
                                isOverLimit
                                    ? 'Limit exceeded by ${totalMinutes - dailyLimitMinutes} minutes!'
                                    : 'Limit: $dailyLimitMinutes minutes',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 12),
                              LinearProgressIndicator(
                                value: totalMinutes / dailyLimitMinutes,
                                backgroundColor: Colors.white.withOpacity(0.3),
                                valueColor: AlwaysStoppedAnimation(
                                  isOverLimit
                                      ? Colors.white
                                      : Colors.white.withOpacity(0.8),
                                ),
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 32),

                  // Set Daily Limit
                  const Text(
                    'Daily Screen Time Limit',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Set maximum daily screen time (in minutes)',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _dailyLimitController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: AppTheme.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'e.g., 120 (2 hours)',
                            hintStyle: const TextStyle(
                              color: AppTheme.textMuted,
                            ),
                            filled: true,
                            fillColor: AppTheme.cardBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            suffixText: 'minutes',
                            suffixStyle: const TextStyle(
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed:
                                _isUpdating
                                    ? null
                                    : () async {
                                      final limitText =
                                          _dailyLimitController.text.trim();
                                      if (limitText.isEmpty) {
                                        Get.snackbar(
                                          'Invalid Input',
                                          'Please enter a time limit',
                                          snackPosition: SnackPosition.BOTTOM,
                                          backgroundColor: AppTheme.error,
                                          colorText: Colors.white,
                                        );
                                        return;
                                      }

                                      final limit = int.tryParse(limitText);
                                      if (limit == null || limit <= 0) {
                                        Get.snackbar(
                                          'Invalid Input',
                                          'Please enter a valid number of minutes',
                                          snackPosition: SnackPosition.BOTTOM,
                                          backgroundColor: AppTheme.error,
                                          colorText: Colors.white,
                                        );
                                        return;
                                      }

                                      setState(() => _isUpdating = true);

                                      try {
                                        await FirebaseFirestore.instance
                                            .collection('users')
                                            .doc(selectedChild.uid)
                                            .collection('restrictions')
                                            .doc('screenTime')
                                            .set({
                                              'dailyLimitMinutes': limit,
                                              'updatedAt':
                                                  FieldValue.serverTimestamp(),
                                            });

                                        Get.snackbar(
                                          'Limit Updated',
                                          'Daily screen time limit set to $limit minutes',
                                          snackPosition: SnackPosition.BOTTOM,
                                          backgroundColor: AppTheme.success,
                                          colorText: Colors.white,
                                          margin: const EdgeInsets.all(16),
                                          borderRadius: 12,
                                        );
                                      } catch (e) {
                                        Get.snackbar(
                                          'Error',
                                          'Failed to update limit: $e',
                                          snackPosition: SnackPosition.BOTTOM,
                                          backgroundColor: AppTheme.error,
                                          colorText: Colors.white,
                                        );
                                      } finally {
                                        setState(() => _isUpdating = false);
                                      }
                                    },
                            icon:
                                _isUpdating
                                    ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation(
                                          Colors.white,
                                        ),
                                      ),
                                    )
                                    : const Icon(Icons.save),
                            label: Text(
                              _isUpdating ? 'Updating...' : 'Update Limit',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryPurple,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        if (dailyLimitMinutes > 0) ...[
                          const SizedBox(height: 16),
                          Center(
                            child: TextButton.icon(
                              onPressed:
                                  _isUpdating
                                      ? null
                                      : () async {
                                        setState(() => _isUpdating = true);
                                        try {
                                          await FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(selectedChild.uid)
                                              .collection('restrictions')
                                              .doc('screenTime')
                                              .delete();

                                          _dailyLimitController.clear();

                                          Get.snackbar(
                                            'Limit Removed',
                                            'Screen time limit has been removed',
                                            snackPosition: SnackPosition.BOTTOM,
                                            backgroundColor: AppTheme.cardBg,
                                            colorText: AppTheme.textPrimary,
                                          );
                                        } catch (e) {
                                          Get.snackbar(
                                            'Error',
                                            'Failed to remove limit: $e',
                                            snackPosition: SnackPosition.BOTTOM,
                                            backgroundColor: AppTheme.error,
                                            colorText: Colors.white,
                                          );
                                        } finally {
                                          setState(() => _isUpdating = false);
                                        }
                                      },
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppTheme.error,
                              ),
                              label: const Text(
                                'Remove Limit',
                                style: TextStyle(color: AppTheme.error),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Quick Presets
                  const Text(
                    'Quick Presets',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _PresetChip(
                        label: '30 min',
                        minutes: 30,
                        onTap: () => _dailyLimitController.text = '30',
                      ),
                      _PresetChip(
                        label: '1 hour',
                        minutes: 60,
                        onTap: () => _dailyLimitController.text = '60',
                      ),
                      _PresetChip(
                        label: '2 hours',
                        minutes: 120,
                        onTap: () => _dailyLimitController.text = '120',
                      ),
                      _PresetChip(
                        label: '3 hours',
                        minutes: 180,
                        onTap: () => _dailyLimitController.text = '180',
                      ),
                      _PresetChip(
                        label: '4 hours',
                        minutes: 240,
                        onTap: () => _dailyLimitController.text = '240',
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final int minutes;
  final VoidCallback onTap;

  const _PresetChip({
    required this.label,
    required this.minutes,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.primaryBlue.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.primaryBlue.withOpacity(0.3)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppTheme.primaryBlue,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
