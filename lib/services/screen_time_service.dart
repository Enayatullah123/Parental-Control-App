import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';
import 'package:parental_control_app/services/native_bridge.dart';
import 'package:parental_control_app/services/alert_service.dart';
import 'package:parental_control_app/utils/logger.dart';

class ScreenTimeService extends GetxService {
  final NativeBridge _nativeBridge = Get.find<NativeBridge>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AlertService _alertService = Get.put(AlertService());

  final RxInt dailyLimitMinutes = 120.obs; // Default 2 hours
  final RxInt usedMinutes = 0.obs;
  final RxBool isLocked = false.obs;

  Box? _settingsBox;

  @override
  void onInit() {
    super.onInit();
    _loadSavedLimit();
  }

  Future<void> _loadSavedLimit() async {
    try {
      // Load from Hive first (offline)
      _settingsBox = await Hive.openBox('screen_time_settings');
      final savedLimit = _settingsBox?.get('dailyLimit');
      if (savedLimit != null) {
        dailyLimitMinutes.value = savedLimit as int;
      }

      // Then sync from Firestore
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc =
            await _firestore
                .collection('users')
                .doc(user.uid)
                .collection('settings')
                .doc('screenTime')
                .get();

        if (doc.exists && doc.data() != null) {
          final limit = doc.data()!['dailyLimitMinutes'] as int?;
          if (limit != null) {
            dailyLimitMinutes.value = limit;
            await _settingsBox?.put('dailyLimit', limit);
          }
        }
      }
      Logger.success(
        'Screen time limit loaded: ${dailyLimitMinutes.value} min',
        tag: 'ScreenTimeService',
      );
    } catch (e, stack) {
      Logger.error(
        'Error loading saved limit',
        tag: 'ScreenTimeService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  void updateUsage(int minutes) {
    usedMinutes.value = minutes;
    checkLimit();
  }

  Future<void> setLimit(int minutes) async {
    dailyLimitMinutes.value = minutes;
    checkLimit();
    await _saveLimit(minutes);
  }

  Future<void> _saveLimit(int minutes) async {
    try {
      // Save to Hive
      await _settingsBox?.put('dailyLimit', minutes);

      // Save to Firestore
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('settings')
            .doc('screenTime')
            .set({
              'dailyLimitMinutes': minutes,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
        Logger.success(
          'Screen time limit saved: $minutes min',
          tag: 'ScreenTimeService',
        );
      }
    } catch (e, stack) {
      Logger.error(
        'Error saving limit',
        tag: 'ScreenTimeService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<void> checkLimit() async {
    if (usedMinutes.value >= dailyLimitMinutes.value && !isLocked.value) {
      await lockDevice();
      await _alertService.sendAlert(
        title: 'Screen Time Limit Reached',
        body:
            'Daily limit of ${dailyLimitMinutes.value} minutes reached. Device locked.',
        type: 'limit',
      );
    }
  }

  Future<void> lockDevice() async {
    try {
      await _nativeBridge.lockDevice();
      isLocked.value = true;
      Logger.success('Device locked', tag: 'ScreenTimeService');
    } catch (e, stack) {
      Logger.error(
        'Error locking device',
        tag: 'ScreenTimeService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<void> unlockDevice() async {
    isLocked.value = false;
    Logger.log('Device unlocked (flag cleared)', tag: 'ScreenTimeService');
  }

  Future<void> resetDailyUsage() async {
    usedMinutes.value = 0;
    isLocked.value = false;
    Logger.log('Daily usage reset', tag: 'ScreenTimeService');
  }
}
