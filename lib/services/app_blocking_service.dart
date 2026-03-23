import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parental_control_app/models/installed_app_model.dart';
import 'package:parental_control_app/services/native_bridge.dart';
import 'package:parental_control_app/services/alert_service.dart';
import 'package:parental_control_app/services/foreground_service_channel.dart';
import 'package:parental_control_app/utils/logger.dart';

class AppBlockingService extends GetxService {
  final NativeBridge _nativeBridge = Get.find<NativeBridge>();
  final AlertService _alertService = Get.put(AlertService());
  final ForegroundServiceChannel _foregroundService = Get.put(
    ForegroundServiceChannel(),
  );
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final RxList<InstalledAppModel> installedApps = <InstalledAppModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxInt blockedAppsCount = 0.obs;
  final RxMap<String, int> blockingAttempts = <String, int>{}.obs;

  // Track previous app list for new installation detection
  List<String> _previousPackageNames = [];

  @override
  void onInit() {
    super.onInit();
    _initializeService();
  }

  Future<void> _initializeService() async {
    try {
      Logger.info(
        'Initializing App Blocking Service...',
        tag: 'AppBlockingService',
      );

      // CRITICAL: Fetch installed apps FIRST
      await fetchInstalledApps();
      Logger.success(
        'Installed apps loaded, now syncing blocked apps...',
        tag: 'AppBlockingService',
      );

      // THEN sync blocked apps from Firestore (this needs the installed apps list)
      await syncBlockedApps();

      // Listen for app blocking events from native side
      _nativeBridge.onAppBlocked.listen((packageName) {
        _handleAppBlockingAttempt(packageName);
      });

      Logger.success(
        'App Blocking Service initialized successfully',
        tag: 'AppBlockingService',
      );
    } catch (e, stack) {
      Logger.error(
        'Error initializing App Blocking Service',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Sync blocked apps from parent's Firestore restrictions
  /// This listens to the parent-managed blocked apps list and applies them
  Future<void> syncBlockedApps() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      Logger.info(
        'Syncing blocked apps for user: ${user.uid}',
        tag: 'AppBlockingService',
      );

      // Listen to parent's blocked apps configuration in real-time
      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('restrictions')
          .doc('blockedApps')
          .get(const GetOptions(source: Source.serverAndCache));

      Logger.info(
        'Firestore snapshot exists: ${snapshot.exists}',
        tag: 'AppBlockingService',
      );

      if (!snapshot.exists) {
        Logger.log(
          'No blocked apps configuration found at /users/${user.uid}/restrictions/blockedApps',
          tag: 'AppBlockingService',
        );

        // Set up real-time listener for future changes
        _setupBlockedAppsListener();
        return;
      }

      final data = snapshot.data();
      Logger.info(
        'Blocked apps data from Firestore: $data',
        tag: 'AppBlockingService',
      );

      if (data == null) {
        Logger.warning(
          'Blocked apps document exists but data is null',
          tag: 'AppBlockingService',
        );
        _setupBlockedAppsListener();
        return;
      }

      final blockedPackageNames =
          (data['apps'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          <String>[];

      Logger.info(
        'Found ${blockedPackageNames.length} blocked apps from parent: $blockedPackageNames',
        tag: 'AppBlockingService',
      );

      // Apply blocking/unblocking based on Firestore data
      await _applyBlockedApps(blockedPackageNames);

      // Set up real-time listener for future changes
      _setupBlockedAppsListener();
    } catch (e, stack) {
      Logger.error(
        'Error syncing blocked apps',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  void _setupBlockedAppsListener() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Listen for real-time changes to blocked apps
    _firestore
        .collection('users')
        .doc(user.uid)
        .collection('restrictions')
        .doc('blockedApps')
        .snapshots()
        .listen((snapshot) {
          if (!snapshot.exists) return;

          final data = snapshot.data();
          if (data == null) return;

          final blockedPackageNames =
              (data['apps'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              <String>[];

          Logger.info(
            'Real-time update: ${blockedPackageNames.length} blocked apps',
            tag: 'AppBlockingService',
          );

          // Apply changes immediately
          _applyBlockedApps(blockedPackageNames);
        });
  }

  Future<void> _applyBlockedApps(List<String> blockedPackageNames) async {
    // Block apps that are in the blocked list
    for (int index = 0; index < installedApps.length; index++) {
      if (!installedApps[index].isBlocked &&
          blockedPackageNames.contains(installedApps[index].packageName)) {
        // Block the app
        await _nativeBridge.blockApp(installedApps[index].packageName);

        installedApps[index] = InstalledAppModel(
          appName: installedApps[index].appName,
          packageName: installedApps[index].packageName,
          icon: installedApps[index].icon,
          isBlocked: true,
        );

        Logger.success(
          'Blocked app: ${installedApps[index].appName}',
          tag: 'AppBlockingService',
        );
      }
    }

    // Unblock apps that are no longer in the blocked list
    for (int i = 0; i < installedApps.length; i++) {
      if (installedApps[i].isBlocked &&
          !blockedPackageNames.contains(installedApps[i].packageName)) {
        // Unblock the app
        await _nativeBridge.unblockApp(installedApps[i].packageName);

        installedApps[i] = InstalledAppModel(
          appName: installedApps[i].appName,
          packageName: installedApps[i].packageName,
          icon: installedApps[i].icon,
          isBlocked: false,
        );

        Logger.log(
          'Unblocked app: ${installedApps[i].appName}',
          tag: 'AppBlockingService',
        );
      }
    }

    installedApps.refresh();
    await _updateBlockedAppsInNative();
    _updateBlockedAppsCount();

    Logger.success(
      'Sync complete. ${blockedAppsCount.value} apps now blocked.',
      tag: 'AppBlockingService',
    );
  }

  /// Fetch all installed apps from device
  Future<void> fetchInstalledApps() async {
    try {
      isLoading.value = true;

      final apps = await _nativeBridge.getInstalledApps();
      var newApps =
          apps.map((data) => InstalledAppModel.fromMap(data)).toList();

      // Preserve blocked state from existing list
      // This is critical because native fetch returns isBlocked: false by default
      if (installedApps.isNotEmpty) {
        newApps =
            newApps.map((newApp) {
              final existingApp = installedApps.firstWhere(
                (existing) => existing.packageName == newApp.packageName,
                orElse: () => newApp,
              );
              // If the app was already known and blocked, keep it blocked
              if (existingApp.isBlocked) {
                return newApp.copyWith(isBlocked: true);
              }
              return newApp;
            }).toList();
      }

      // Detect new app installations
      await _detectNewAppInstallations(newApps);

      installedApps.assignAll(newApps);
      _updateBlockedAppsCount();

      // Update blocked apps in accessibility service
      await _updateBlockedAppsInNative();

      Logger.success(
        'Fetched ${installedApps.length} installed apps (Blocked: ${blockedAppsCount.value})',
        tag: 'AppBlockingService',
      );
    } catch (e, stack) {
      Logger.error(
        'Error fetching installed apps',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Detect new app installations and send alerts
  Future<void> _detectNewAppInstallations(
    List<InstalledAppModel> newApps,
  ) async {
    if (_previousPackageNames.isEmpty) {
      // First load, just store the package names
      _previousPackageNames = newApps.map((app) => app.packageName).toList();
      return;
    }

    final newPackageNames = newApps.map((app) => app.packageName).toSet();
    final previousPackageSet = _previousPackageNames.toSet();

    // Find newly installed apps
    final newlyInstalled = newPackageNames.difference(previousPackageSet);

    if (newlyInstalled.isNotEmpty) {
      for (final packageName in newlyInstalled) {
        final app = newApps.firstWhere((a) => a.packageName == packageName);

        // Send alert with app details
        await _alertService.sendAlert(
          title: 'New App Installed',
          body: '${app.appName} (${app.packageName}) has been installed.',
          type: 'install',
          data: {
            'appName': app.appName,
            'packageName': app.packageName,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
          },
        );

        // Store installation event in Firestore
        await _recordAppInstallation(app);

        Logger.warning(
          'New app installed: ${app.appName}',
          tag: 'AppBlockingService',
        );
      }
    }

    // Find uninstalled apps
    final uninstalled = previousPackageSet.difference(newPackageNames);
    if (uninstalled.isNotEmpty) {
      Logger.log(
        'Apps uninstalled: ${uninstalled.join(", ")}',
        tag: 'AppBlockingService',
      );
    }

    // Update previous package list
    _previousPackageNames = newApps.map((app) => app.packageName).toList();
  }

  /// Record app installation in Firestore
  Future<void> _recordAppInstallation(InstalledAppModel app) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('appInstallations')
          .add({
            'appName': app.appName,
            'packageName': app.packageName,
            'timestamp': FieldValue.serverTimestamp(),
            'installedAt': DateTime.now().millisecondsSinceEpoch,
          });
    } catch (e, stack) {
      Logger.error(
        'Error recording app installation',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Block a single app
  Future<void> blockApp(String packageName) async {
    try {
      await _nativeBridge.blockApp(packageName);
      final index = installedApps.indexWhere(
        (app) => app.packageName == packageName,
      );

      if (index != -1) {
        installedApps[index] = InstalledAppModel(
          appName: installedApps[index].appName,
          packageName: installedApps[index].packageName,
          icon: installedApps[index].icon,
          isBlocked: true,
        );
        installedApps.refresh();

        await _updateBlockedAppsInNative();
        await _syncBlockedAppToFirestore(packageName, true);
        _updateBlockedAppsCount();

        Logger.success(
          'Blocked app: ${installedApps[index].appName}',
          tag: 'AppBlockingService',
        );
      }
    } catch (e, stack) {
      Logger.error(
        'Error blocking app: $packageName',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
      rethrow;
    }
  }

  /// Unblock a single app
  Future<void> unblockApp(String packageName) async {
    try {
      await _nativeBridge.unblockApp(packageName);
      final index = installedApps.indexWhere(
        (app) => app.packageName == packageName,
      );

      if (index != -1) {
        installedApps[index] = InstalledAppModel(
          appName: installedApps[index].appName,
          packageName: installedApps[index].packageName,
          icon: installedApps[index].icon,
          isBlocked: false,
        );
        installedApps.refresh();

        await _updateBlockedAppsInNative();
        await _syncBlockedAppToFirestore(packageName, false);
        _updateBlockedAppsCount();

        Logger.success(
          'Unblocked app: ${installedApps[index].appName}',
          tag: 'AppBlockingService',
        );
      }
    } catch (e, stack) {
      Logger.error(
        'Error unblocking app: $packageName',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
      rethrow;
    }
  }

  /// Block multiple apps at once (batch operation)
  Future<void> blockMultipleApps(List<String> packageNames) async {
    try {
      Logger.log(
        'Blocking ${packageNames.length} apps...',
        tag: 'AppBlockingService',
      );

      for (final packageName in packageNames) {
        await _nativeBridge.blockApp(packageName);

        final index = installedApps.indexWhere(
          (app) => app.packageName == packageName,
        );

        if (index != -1) {
          installedApps[index] = InstalledAppModel(
            appName: installedApps[index].appName,
            packageName: installedApps[index].packageName,
            icon: installedApps[index].icon,
            isBlocked: true,
          );
        }
      }

      installedApps.refresh();
      await _updateBlockedAppsInNative();
      await _batchSyncBlockedAppsToFirestore(packageNames, true);
      _updateBlockedAppsCount();

      Logger.success(
        'Blocked ${packageNames.length} apps successfully',
        tag: 'AppBlockingService',
      );
    } catch (e, stack) {
      Logger.error(
        'Error blocking multiple apps',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
      rethrow;
    }
  }

  /// Unblock multiple apps at once (batch operation)
  Future<void> unblockMultipleApps(List<String> packageNames) async {
    try {
      Logger.log(
        'Unblocking ${packageNames.length} apps...',
        tag: 'AppBlockingService',
      );

      for (final packageName in packageNames) {
        await _nativeBridge.unblockApp(packageName);

        final index = installedApps.indexWhere(
          (app) => app.packageName == packageName,
        );

        if (index != -1) {
          installedApps[index] = InstalledAppModel(
            appName: installedApps[index].appName,
            packageName: installedApps[index].packageName,
            icon: installedApps[index].icon,
            isBlocked: false,
          );
        }
      }

      installedApps.refresh();
      await _updateBlockedAppsInNative();
      await _batchSyncBlockedAppsToFirestore(packageNames, false);
      _updateBlockedAppsCount();

      Logger.success(
        'Unblocked ${packageNames.length} apps successfully',
        tag: 'AppBlockingService',
      );
    } catch (e, stack) {
      Logger.error(
        'Error unblocking multiple apps',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
      rethrow;
    }
  }

  /// Sync individual blocked app to Firestore
  Future<void> _syncBlockedAppToFirestore(
    String packageName,
    bool isBlocked,
  ) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final docRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('blockedApps')
          .doc(packageName);

      if (isBlocked) {
        final app = installedApps.firstWhere(
          (a) => a.packageName == packageName,
        );

        await docRef.set({
          'appName': app.appName,
          'packageName': packageName,
          'blockedAt': FieldValue.serverTimestamp(),
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });
      } else {
        await docRef.delete();
      }
    } catch (e, stack) {
      Logger.error(
        'Error syncing blocked app to Firestore',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Batch sync multiple blocked apps to Firestore
  Future<void> _batchSyncBlockedAppsToFirestore(
    List<String> packageNames,
    bool isBlocked,
  ) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final batch = _firestore.batch();

      for (final packageName in packageNames) {
        final docRef = _firestore
            .collection('users')
            .doc(user.uid)
            .collection('blockedApps')
            .doc(packageName);

        if (isBlocked) {
          final app = installedApps.firstWhere(
            (a) => a.packageName == packageName,
            orElse:
                () => InstalledAppModel(
                  appName: packageName,
                  packageName: packageName,
                  icon: null,
                  isBlocked: true,
                ),
          );

          batch.set(docRef, {
            'appName': app.appName,
            'packageName': packageName,
            'blockedAt': FieldValue.serverTimestamp(),
            'timestamp': DateTime.now().millisecondsSinceEpoch,
          });
        } else {
          batch.delete(docRef);
        }
      }

      await batch.commit();

      Logger.success(
        'Synced ${packageNames.length} apps to Firestore',
        tag: 'AppBlockingService',
      );
    } catch (e, stack) {
      Logger.error(
        'Error batch syncing to Firestore',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Update blocked apps list in native accessibility service
  Future<void> _updateBlockedAppsInNative() async {
    try {
      final blockedPackages =
          installedApps
              .where((app) => app.isBlocked)
              .map((app) => app.packageName)
              .toList();

      await _foregroundService.updateBlockedApps(blockedPackages);

      Logger.log(
        'Updated ${blockedPackages.length} blocked apps in native service',
        tag: 'AppBlockingService',
      );
    } catch (e, stack) {
      Logger.error(
        'Error updating blocked apps in native service',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Handle app blocking attempt from native side
  void _handleAppBlockingAttempt(String packageName) {
    // Increment blocking attempt counter
    final currentCount = blockingAttempts[packageName] ?? 0;
    blockingAttempts[packageName] = currentCount + 1;

    // Record attempt in Firestore for analytics
    _recordBlockingAttempt(packageName);

    Logger.warning(
      'App blocking attempt: $packageName (${blockingAttempts[packageName]} times)',
      tag: 'AppBlockingService',
    );
  }

  /// Record blocking attempt in Firestore for analytics
  Future<void> _recordBlockingAttempt(String packageName) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('blockingAttempts')
          .add({
            'packageName': packageName,
            'timestamp': FieldValue.serverTimestamp(),
            'attemptedAt': DateTime.now().millisecondsSinceEpoch,
          });
    } catch (e, stack) {
      Logger.error(
        'Error recording blocking attempt',
        tag: 'AppBlockingService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Update blocked apps count metric
  void _updateBlockedAppsCount() {
    blockedAppsCount.value = installedApps.where((app) => app.isBlocked).length;
  }

  /// Get list of blocked apps
  List<InstalledAppModel> getBlockedApps() {
    return installedApps.where((app) => app.isBlocked).toList();
  }

  /// Get list of unblocked apps
  List<InstalledAppModel> getUnblockedApps() {
    return installedApps.where((app) => !app.isBlocked).toList();
  }

  /// Get most blocked apps (by attempt count)
  List<MapEntry<String, int>> getMostBlockedApps({int limit = 5}) {
    final sorted =
        blockingAttempts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(limit).toList();
  }

  /// Get blocking statistics
  Map<String, dynamic> getBlockingStats() {
    return {
      'totalApps': installedApps.length,
      'blockedApps': blockedAppsCount.value,
      'unblockedApps': installedApps.length - blockedAppsCount.value,
      'totalBlockingAttempts': blockingAttempts.values.fold<int>(
        0,
        (sum, count) => sum + count,
      ),
      'appsWithAttempts': blockingAttempts.length,
    };
  }

  /// Check if an app is currently blocked
  bool isAppBlocked(String packageName) {
    final app = installedApps.firstWhere(
      (a) => a.packageName == packageName,
      orElse:
          () => InstalledAppModel(
            appName: '',
            packageName: '',
            icon: null,
            isBlocked: false,
          ),
    );
    return app.isBlocked;
  }

  @override
  void onClose() {
    // Clean up if needed
    super.onClose();
  }
}
