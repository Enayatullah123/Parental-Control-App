import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/models/call_log_model.dart';
import 'package:parental_control_app/controllers/child_selector_controller.dart';
import 'package:parental_control_app/services/child_data_service.dart';
import 'package:intl/intl.dart';

class CallLogsView extends StatelessWidget {
  const CallLogsView({super.key});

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
            child != null ? '${child.name}\'s Call Logs' : 'Call Logs',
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

        return StreamBuilder<List<CallLogModel>>(
          stream: childDataService.streamCallLogs(selectedChild.uid),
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

            final callLogs = snapshot.data ?? [];

            if (callLogs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.phone_disabled_outlined,
                      size: 64,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No call logs yet',
                      style: AppTheme.darkTheme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Logs will appear when ${selectedChild.name} makes or receives calls',
                      style: const TextStyle(color: AppTheme.textMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: callLogs.length,
              itemBuilder: (context, index) {
                final log = callLogs[index];
                final formattedDate = DateFormat(
                  'MMM dd, yyyy hh:mm a',
                ).format(log.timestamp);
                final durationMinutes = (log.durationSeconds / 60).floor();
                final durationSeconds = log.durationSeconds % 60;

                IconData callIcon;
                Color callColor;
                switch (log.direction.toLowerCase()) {
                  case 'incoming':
                    callIcon = Icons.call_received;
                    callColor = AppTheme.success;
                    break;
                  case 'outgoing':
                    callIcon = Icons.call_made;
                    callColor = AppTheme.primaryBlue;
                    break;
                  case 'missed':
                    callIcon = Icons.call_missed;
                    callColor = AppTheme.error;
                    break;
                  default:
                    callIcon = Icons.phone;
                    callColor = AppTheme.textMuted;
                }

                return Card(
                  color: Colors.white10,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: callColor.withOpacity(0.2),
                      child: Icon(callIcon, color: callColor, size: 20),
                    ),
                    title: Text(
                      log.phoneNumber,
                      style: AppTheme.darkTheme.textTheme.titleMedium,
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formattedDate,
                          style: AppTheme.darkTheme.textTheme.bodySmall,
                        ),
                        if (log.durationSeconds > 0)
                          Text(
                            'Duration: ${durationMinutes}m ${durationSeconds}s',
                            style: AppTheme.darkTheme.textTheme.bodySmall
                                ?.copyWith(color: AppTheme.textMuted),
                          ),
                      ],
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: callColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        log.direction.toUpperCase(),
                        style: TextStyle(
                          color: callColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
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
