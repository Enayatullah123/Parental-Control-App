import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parental_control_app/models/app_usage_model.dart';
import 'package:parental_control_app/services/native_bridge.dart';
import 'package:parental_control_app/utils/logger.dart';

class AppUsageService extends GetxService {
  final NativeBridge _nativeBridge = Get.find<NativeBridge>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RxList<AppUsageModel> usageStats = <AppUsageModel>[].obs;

  Future<void> fetchUsageStats() async {
    try {
      final data = await _nativeBridge.getUsageStats();
      usageStats.value = data.map((e) => AppUsageModel.fromMap(e)).toList();
      Logger.success(
        'Fetched ${usageStats.length} app usage stats',
        tag: 'AppUsageService',
      );

      // Sync to Firestore
      await _syncToFirestore();
    } catch (e, stack) {
      Logger.error(
        'Error fetching usage stats',
        tag: 'AppUsageService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<void> _syncToFirestore() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final batch = _firestore.batch();
      final collectionRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('appUsage');

      for (final usage in usageStats) {
        final docRef = collectionRef.doc(
          '${usage.packageName}_${DateTime.now().millisecondsSinceEpoch}',
        );
        batch.set(docRef, usage.toMap());
      }

      await batch.commit();
      Logger.success(
        'Synced ${usageStats.length} usage records to Firestore',
        tag: 'AppUsageService',
      );
    } catch (e, stack) {
      Logger.error(
        'Error syncing usage to Firestore',
        tag: 'AppUsageService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Get formatted total usage time for today (e.g., "2h 15m")
  String get formattedTotalScreenTime {
    final totalMs = getTotalUsageToday();
    final duration = Duration(milliseconds: totalMs);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    return '${hours}h ${minutes}m';
  }

  /// Get total usage time for today (in milliseconds)
  int getTotalUsageToday() {
    return usageStats.fold<int>(
      0,
      (sum, app) => (sum + (app.usageTime * 1000)).toInt(),
    );
  }

  /// Get most used apps
  List<AppUsageModel> getMostUsedApps({int limit = 5}) {
    final sorted = List<AppUsageModel>.from(usageStats)
      ..sort((a, b) => b.usageTime.compareTo(a.usageTime));
    return sorted.take(limit).toList();
  }
}
