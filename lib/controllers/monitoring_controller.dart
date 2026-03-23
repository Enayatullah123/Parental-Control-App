import 'dart:async';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:parental_control_app/services/native_bridge.dart';
import 'package:parental_control_app/services/log_service.dart';
import 'package:parental_control_app/services/app_usage_service.dart';
import 'package:parental_control_app/services/app_blocking_service.dart';
import 'package:parental_control_app/services/installed_apps_service.dart';
import 'package:parental_control_app/services/remote_command_service.dart';
import 'package:parental_control_app/services/screen_time_service.dart';
import 'package:parental_control_app/services/location_service.dart';
import 'package:parental_control_app/services/foreground_service_channel.dart';
import 'package:parental_control_app/services/alert_service.dart';
import 'package:parental_control_app/utils/logger.dart';

class MonitoringController extends GetxController {
  final NativeBridge nativeBridge;
  final LogService logService;
  final AppUsageService appUsageService = Get.put(AppUsageService());
  final AppBlockingService appBlockingService = Get.put(AppBlockingService());
  final InstalledAppsService installedAppsService = Get.put(
    InstalledAppsService(),
  );
  final RemoteCommandService remoteCommandService = Get.put(
    RemoteCommandService(),
  );
  final ScreenTimeService screenTimeService = Get.put(ScreenTimeService());
  final LocationService locationService = Get.put(LocationService());

  final ForegroundServiceChannel foregroundServiceChannel = Get.put(
    ForegroundServiceChannel(),
  );
  final AlertService alertService = Get.put(AlertService());

  MonitoringController({required this.nativeBridge, required this.logService});

  final RxBool monitoring = false.obs;
  final RxBool isLoading = false.obs;
  final RxString lastSyncStatus = 'Not synced'.obs;

  StreamSubscription<Map<String, dynamic>>? _smsSub;
  StreamSubscription<Map<String, dynamic>>? _callSub;
  StreamSubscription<Map<String, dynamic>>? _appOpenedSub;
  StreamSubscription<String>? _appBlockedSub;
  StreamSubscription<void>? _adminDisableSub;

  // Periodic timers for data collection
  Timer? _appUsageTimer;
  Timer? _installedAppsTimer;
  Timer? _blockedAppsTimer;
  Timer? _locationLogTimer;

  @override
  void onInit() {
    super.onInit();
    // Auto-start monitoring when controller is initialized
    start();
  }

  Future<void> start() async {
    if (monitoring.value) return;

    Logger.info('Starting monitoring...', tag: 'MonitoringController');
    isLoading.value = true;

    try {
      monitoring.value = true;

      // Start heartbeat
      _startHeartbeat();

      // Start foreground service to keep app alive
      await foregroundServiceChannel.startMonitoringService();

      // Subscribe to native event streams
      _smsSub = nativeBridge.onSmsCaptured.listen((Map<String, dynamic> event) {
        Logger.info('SMS captured', tag: 'MonitoringController');
        logService.addSmsLog(event);
      });

      _callSub = nativeBridge.onCallCaptured.listen((
        Map<String, dynamic> event,
      ) {
        Logger.info('Call captured', tag: 'MonitoringController');
        logService.addCallLog(event);
      });

      _appOpenedSub = nativeBridge.onAppOpened.listen((
        Map<String, dynamic> event,
      ) {
        Logger.info(
          'App opened: ${event['packageName']}',
          tag: 'MonitoringController',
        );
        // Trigger usage stats update when app opens
        appUsageService.fetchUsageStats();
      });

      _appBlockedSub = nativeBridge.onAppBlocked.listen((String packageName) {
        Logger.warning(
          'App blocked: $packageName',
          tag: 'MonitoringController',
        );
        // Send FCM notification to parent
        alertService.sendAlert(
          title: '🚫 Blocked App Attempt',
          body: 'Child tried to open a blocked app: $packageName',
          type: 'blocked_app',
          data: {
            'packageName': packageName,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
          },
        );
      });

      _adminDisableSub = nativeBridge.onAdminDisableRequested.listen((_) {
        Logger.warning(
          'Admin disable requested! Sending tamper alert...',
          tag: 'MonitoringController',
        );
        alertService.sendAlert(
          title: 'Tamper Alert',
          body: 'Child is attempting to disable uninstall protection!',
          type: 'tamper',
          data: {
            'timestamp': DateTime.now().millisecondsSinceEpoch,
            'action': 'disable_admin',
          },
        );
      });

      // Start native monitoring
      await nativeBridge.startMonitoring();

      // Start remote command listener
      await remoteCommandService.startListening();

      // Initial data collection
      await _performInitialSync();

      // Set up periodic data collection timers
      _setupPeriodicTimers();

      lastSyncStatus.value =
          'Synced at ${DateTime.now().toString().substring(11, 16)}';

      Logger.success(
        'Monitoring started successfully',
        tag: 'MonitoringController',
      );
    } catch (e, stack) {
      Logger.error(
        'Error starting monitoring',
        tag: 'MonitoringController',
        error: e,
        stackTrace: stack,
      );
      monitoring.value = false;
      lastSyncStatus.value = 'Sync failed';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _performInitialSync() async {
    Logger.info('Performing initial data sync...', tag: 'MonitoringController');

    // Collect and sync all data
    await Future.wait([
      appUsageService.fetchUsageStats(),
      installedAppsService.fetchAndSync(),
      appBlockingService.fetchInstalledApps(),
    ]);

    Logger.success('Initial sync completed', tag: 'MonitoringController');
  }

  void _setupPeriodicTimers() {
    // Sync app usage every 5 minutes
    _appUsageTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
      Logger.info('Periodic app usage sync', tag: 'MonitoringController');
      await appUsageService.fetchUsageStats();
      lastSyncStatus.value =
          'Synced at ${DateTime.now().toString().substring(11, 16)}';
    });

    // Sync installed apps every 30 minutes
    _installedAppsTimer = Timer.periodic(const Duration(minutes: 30), (
      _,
    ) async {
      Logger.info('Periodic installed apps sync', tag: 'MonitoringController');
      await installedAppsService.fetchAndSync();
    });

    // Sync blocked apps every 5 minutes
    _blockedAppsTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
      Logger.info('Periodic blocked apps sync', tag: 'MonitoringController');
      await appBlockingService.syncBlockedApps();
    });

    Logger.info('Periodic timers set up', tag: 'MonitoringController');
  }

  Future<void> stop() async {
    if (!monitoring.value) return;

    Logger.info('Stopping monitoring...', tag: 'MonitoringController');
    isLoading.value = true;

    try {
      monitoring.value = false;

      _heartbeatTimer?.cancel();
      await _sendHeartbeat(false);

      // Stop native monitoring
      await nativeBridge.stopMonitoring();

      // Stop remote command listener
      await remoteCommandService.stopListening();

      // Cancel event stream subscriptions
      await _smsSub?.cancel();
      await _callSub?.cancel();
      await _appOpenedSub?.cancel();
      await _appBlockedSub?.cancel();
      await _adminDisableSub?.cancel();

      // Cancel periodic timers
      _appUsageTimer?.cancel();
      _installedAppsTimer?.cancel();
      _blockedAppsTimer?.cancel();
      _locationLogTimer?.cancel();

      lastSyncStatus.value = 'Monitoring stopped';

      Logger.success('Monitoring stopped', tag: 'MonitoringController');
    } catch (e, stack) {
      Logger.error(
        'Error stopping monitoring',
        tag: 'MonitoringController',
        error: e,
        stackTrace: stack,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Manual sync trigger
  Future<void> syncNow() async {
    if (!monitoring.value) {
      Logger.warning(
        'Cannot sync while monitoring is stopped',
        tag: 'MonitoringController',
      );
      return;
    }

    Logger.info('Manual sync triggered', tag: 'MonitoringController');
    lastSyncStatus.value = 'Syncing...';

    try {
      await _performInitialSync();
      lastSyncStatus.value =
          'Synced at ${DateTime.now().toString().substring(11, 16)}';
    } catch (e, stack) {
      Logger.error(
        'Error in manual sync',
        tag: 'MonitoringController',
        error: e,
        stackTrace: stack,
      );
      lastSyncStatus.value = 'Sync failed';
    }
  }

  // Heartbeat timer
  Timer? _heartbeatTimer;

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    Logger.info('Starting heartbeat timer', tag: 'MonitoringController');
    // Send immediate heartbeat
    _sendHeartbeat(true);
    // Schedule periodic heartbeat
    _heartbeatTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _sendHeartbeat(true);
    });
  }

  Future<void> _sendHeartbeat(bool isOnline) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      Logger.info(
        'Sending heartbeat for user: ${user?.uid}, isOnline: $isOnline',
        tag: 'MonitoringController',
      );
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
              'lastSeen': FieldValue.serverTimestamp(),
              'isOnline': isOnline,
            });
        Logger.success(
          'Heartbeat sent successfully',
          tag: 'MonitoringController',
        );
      } else {
        Logger.warning(
          'No user logged in, skipping heartbeat',
          tag: 'MonitoringController',
        );
      }
    } catch (e) {
      Logger.error(
        'Failed to send heartbeat',
        tag: 'MonitoringController',
        error: e,
      );
    }
  }

  @override
  void onClose() {
    _smsSub?.cancel();
    _callSub?.cancel();
    _appOpenedSub?.cancel();
    _appBlockedSub?.cancel();
    _adminDisableSub?.cancel();
    _appUsageTimer?.cancel();
    _installedAppsTimer?.cancel();
    _blockedAppsTimer?.cancel();
    _locationLogTimer?.cancel();
    _heartbeatTimer?.cancel();
    _sendHeartbeat(false); // Set offline on close
    super.onClose();
  }
}
