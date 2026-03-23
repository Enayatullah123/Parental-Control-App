import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:parental_control_app/models/app_usage_model.dart';
import 'package:parental_control_app/models/installed_app_model.dart';
import 'package:parental_control_app/models/call_log_model.dart';
import 'package:parental_control_app/models/sms_log_model.dart';
import 'package:parental_control_app/utils/logger.dart';

/// Service for parents to fetch child data from Firestore
class ChildDataService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== APP USAGE ====================

  /// Stream child's app usage stats in real-time
  Stream<List<AppUsageModel>> streamAppUsage(String childUid) {
    return _firestore
        .collection('users')
        .doc(childUid)
        .collection('appUsage')
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AppUsageModel.fromMap(doc.data()))
              .toList();
        });
  }

  /// Fetch child's app usage stats (one-time)
  Future<List<AppUsageModel>> fetchAppUsage(String childUid) async {
    try {
      final snapshot =
          await _firestore
              .collection('users')
              .doc(childUid)
              .collection('appUsage')
              .orderBy('timestamp', descending: true)
              .limit(100)
              .get();

      return snapshot.docs
          .map((doc) => AppUsageModel.fromMap(doc.data()))
          .toList();
    } catch (e, stack) {
      Logger.error(
        'Error fetching app usage for child',
        tag: 'ChildDataService',
        error: e,
        stackTrace: stack,
      );
      return [];
    }
  }

  // ==================== INSTALLED APPS ====================

  /// Stream child's installed apps in real-time
  Stream<List<InstalledAppModel>> streamInstalledApps(String childUid) {
    return _firestore
        .collection('users')
        .doc(childUid)
        .collection('installedApps')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => InstalledAppModel.fromMap(doc.data()))
              .toList();
        });
  }

  /// Fetch child's installed apps (one-time)
  Future<List<InstalledAppModel>> fetchInstalledApps(String childUid) async {
    try {
      final snapshot =
          await _firestore
              .collection('users')
              .doc(childUid)
              .collection('installedApps')
              .get();

      return snapshot.docs
          .map((doc) => InstalledAppModel.fromMap(doc.data()))
          .toList();
    } catch (e, stack) {
      Logger.error(
        'Error fetching installed apps for child',
        tag: 'ChildDataService',
        error: e,
        stackTrace: stack,
      );
      return [];
    }
  }

  // ==================== CALL LOGS ====================

  /// Stream child's call logs in real-time
  Stream<List<CallLogModel>> streamCallLogs(
    String childUid, {
    int limit = 100,
  }) {
    return _firestore
        .collection('users')
        .doc(childUid)
        .collection('callLogs')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => CallLogModel.fromMap(doc.data()))
              .toList();
        });
  }

  /// Fetch child's call logs (one-time)
  Future<List<CallLogModel>> fetchCallLogs(
    String childUid, {
    int limit = 100,
  }) async {
    try {
      final snapshot =
          await _firestore
              .collection('users')
              .doc(childUid)
              .collection('callLogs')
              .orderBy('timestamp', descending: true)
              .limit(limit)
              .get();

      return snapshot.docs
          .map((doc) => CallLogModel.fromMap(doc.data()))
          .toList();
    } catch (e, stack) {
      Logger.error(
        'Error fetching call logs for child',
        tag: 'ChildDataService',
        error: e,
        stackTrace: stack,
      );
      return [];
    }
  }

  // ==================== SMS LOGS ====================

  /// Stream child's SMS logs in real-time
  Stream<List<SmsLogModel>> streamSmsLogs(String childUid, {int limit = 100}) {
    return _firestore
        .collection('users')
        .doc(childUid)
        .collection('smsLogs')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => SmsLogModel.fromMap(doc.data()))
              .toList();
        });
  }

  /// Fetch child's SMS logs (one-time)
  Future<List<SmsLogModel>> fetchSmsLogs(
    String childUid, {
    int limit = 100,
  }) async {
    try {
      final snapshot =
          await _firestore
              .collection('users')
              .doc(childUid)
              .collection('smsLogs')
              .orderBy('timestamp', descending: true)
              .limit(limit)
              .get();

      return snapshot.docs
          .map((doc) => SmsLogModel.fromMap(doc.data()))
          .toList();
    } catch (e, stack) {
      Logger.error(
        'Error fetching SMS logs for child',
        tag: 'ChildDataService',
        error: e,
        stackTrace: stack,
      );
      return [];
    }
  }

  // ==================== RESTRICTIONS ====================

  /// Update blocked apps for child
  Future<void> updateBlockedApps(
    String childUid,
    List<String> blockedApps,
  ) async {
    try {
      await _firestore
          .collection('users')
          .doc(childUid)
          .collection('restrictions')
          .doc('blockedApps')
          .set({
            'apps': blockedApps,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      Logger.success('Updated blocked apps for child', tag: 'ChildDataService');
    } catch (e, stack) {
      Logger.error(
        'Error updating blocked apps',
        tag: 'ChildDataService',
        error: e,
        stackTrace: stack,
      );
      rethrow;
    }
  }

  /// Stream blocked apps for child
  Stream<List<String>> streamBlockedApps(String childUid) {
    return _firestore
        .collection('users')
        .doc(childUid)
        .collection('restrictions')
        .doc('blockedApps')
        .snapshots()
        .map((snapshot) {
          if (!snapshot.exists) return <String>[];
          final data = snapshot.data();
          return (data?['apps'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              <String>[];
        });
  }

  // ==================== STATISTICS ====================

  /// Get aggregated child statistics
  Future<Map<String, dynamic>> getChildStats(String childUid) async {
    try {
      final appUsage = await fetchAppUsage(childUid);
      final totalUsageSeconds = appUsage.fold<double>(
        0,
        (sum, app) => sum + app.usageTime,
      );

      final installedApps = await fetchInstalledApps(childUid);
      final blockedAppsSnapshot =
          await _firestore
              .collection('users')
              .doc(childUid)
              .collection('restrictions')
              .doc('blockedApps')
              .get();

      final blockedAppsCount =
          blockedAppsSnapshot.exists
              ? ((blockedAppsSnapshot.data()?['apps'] as List<dynamic>?)
                      ?.length ??
                  0)
              : 0;

      return {
        'totalScreenTime': totalUsageSeconds,
        'totalApps': installedApps.length,
        'blockedApps': blockedAppsCount,
        'mostUsedApp': appUsage.isNotEmpty ? appUsage.first.appName : null,
      };
    } catch (e, stack) {
      Logger.error(
        'Error fetching child stats',
        tag: 'ChildDataService',
        error: e,
        stackTrace: stack,
      );
      return {};
    }
  }
}
