import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/controllers/log_controller.dart';
import 'package:parental_control_app/models/user_model.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/widgets/modern_button.dart';

class ChildDetailScreen extends StatelessWidget {
  const ChildDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String childUid =
        Get.arguments != null ? Get.arguments['childId'] : "";
    final LogController controller = Get.put(LogController());
    controller.startListening(childUid);

    return AnimatedBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            'Child Details',
            style: TextStyle(color: AppTheme.textPrimary),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppTheme.textPrimary,
            ),
            onPressed: () => Get.back(),
          ),
        ),
        body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream:
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(childUid)
                  .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final userData = snapshot.data!.data();
            final user = userData != null ? UserModel.fromJson(userData) : null;

            return Column(
              children: [
                if (user != null) _buildStatusCard(user.status),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: ModernButton(
                    label: 'Open Screen Viewer',
                    icon: Icons.screen_share_rounded,
                    onPressed:
                        () => Get.toNamed(
                          '/share/parent',
                          arguments: {"childId": childUid},
                        ),
                  ),
                ),

                Expanded(
                  child: DefaultTabController(
                    length: 2,
                    child: Column(
                      children: <Widget>[
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: AppTheme.cardBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.05),
                            ),
                          ),
                          child: TabBar(
                            indicator: BoxDecoration(
                              color: AppTheme.primaryPurple,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            labelColor: Colors.white,
                            unselectedLabelColor: AppTheme.textSecondary,
                            tabs: const <Widget>[
                              Tab(text: 'Call Logs'),
                              Tab(text: 'SMS Logs'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: TabBarView(
                            children: <Widget>[
                              _buildCallLogsList(controller),
                              _buildSmsLogsList(controller),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatusCard(UserStatus? status) {
    final int lastSeenDiff =
        status != null
            ? DateTime.now().millisecondsSinceEpoch - status.lastSeen
            : -1;
    final bool isOnline = lastSeenDiff != -1 && lastSeenDiff < 60000; // 1 min
    final bool isPotentiallyUninstalled = lastSeenDiff > 300000; // 5 mins

    Color statusColor = isOnline ? AppTheme.success : AppTheme.textMuted;
    String statusText = isOnline ? "Online" : "Offline";
    IconData statusIcon =
        isOnline ? Icons.check_circle_rounded : Icons.offline_bolt_rounded;

    if (isPotentiallyUninstalled) {
      statusColor = AppTheme.error;
      statusText = "Potentially Uninstalled";
      statusIcon = Icons.warning_rounded;
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: statusColor.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(statusIcon, color: statusColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "App Status",
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (!isOnline && lastSeenDiff != -1)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      "Last seen: ${_formatDuration(Duration(milliseconds: lastSeenDiff))} ago",
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    if (duration.inDays > 0) return '${duration.inDays}d';
    if (duration.inHours > 0) return '${duration.inHours}h';
    if (duration.inMinutes > 0) return '${duration.inMinutes}m';
    return 'Just now';
  }

  Widget _buildCallLogsList(LogController controller) {
    return Obx(() {
      if (controller.callLogs.isEmpty) {
        return const Center(
          child: Text(
            'No call logs available',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        itemCount: controller.callLogs.length,
        itemBuilder: (BuildContext context, int index) {
          final item = controller.callLogs[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppTheme.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.phone_rounded,
                  color: AppTheme.primaryBlue,
                  size: 20,
                ),
              ),
              title: Text(
                item.phoneNumber,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Row(
                children: [
                  Icon(
                    item.direction.toLowerCase().contains('incoming')
                        ? Icons.call_received
                        : Icons.call_made,
                    size: 14,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${item.durationSeconds}s',
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
              trailing: Text(
                _formatDate(
                  DateTime.fromMillisecondsSinceEpoch(
                    item.timestamp.millisecondsSinceEpoch,
                  ),
                ),
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ),
          );
        },
      );
    });
  }

  Widget _buildSmsLogsList(LogController controller) {
    return Obx(() {
      if (controller.smsLogs.isEmpty) {
        return const Center(
          child: Text(
            'No SMS logs available',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        itemCount: controller.smsLogs.length,
        itemBuilder: (BuildContext context, int index) {
          final item = controller.smsLogs[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppTheme.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.accentPink.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.message_rounded,
                  color: AppTheme.accentPink,
                  size: 20,
                ),
              ),
              title: Text(
                item.phoneNumber,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                item.messageSnippet,
                style: const TextStyle(color: AppTheme.textSecondary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Text(
                _formatDate(
                  DateTime.fromMillisecondsSinceEpoch(
                    item.timestamp.millisecondsSinceEpoch,
                  ),
                ),
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ),
          );
        },
      );
    });
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
