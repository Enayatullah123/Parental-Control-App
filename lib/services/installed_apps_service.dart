import 'dart:async';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parental_control_app/models/installed_app_model.dart';
import 'package:parental_control_app/services/native_bridge.dart';
import 'package:parental_control_app/utils/logger.dart';

/// Service for monitoring installed apps on child device
class InstalledAppsService extends GetxService {
  final NativeBridge _nativeBridge = Get.find<NativeBridge>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final RxList<InstalledAppModel> installedApps = <InstalledAppModel>[].obs;
  final RxBool isSyncing = false.obs;
  DateTime? lastSyncTime;

  /// Fetch installed apps from device and sync to Firestore
  Future<void> fetchAndSync() async {
    if (isSyncing.value) {
      Logger.info('Sync already in progress', tag: 'InstalledAppsService');
      return;
    }

    isSyncing.value = true;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        Logger.warning('No user logged in', tag: 'InstalledAppsService');
        return;
      }

      // Fetch from native
      final data = await _nativeBridge.getInstalledApps();
      final apps = data.map((e) => InstalledAppModel.fromMap(e)).toList();

      installedApps.value = apps;

      Logger.success(
        'Fetched ${apps.length} installed apps',
        tag: 'InstalledAppsService',
      );

      // Sync to Firestore
      await _syncToFirestore(user.uid, apps);
      lastSyncTime = DateTime.now();
    } catch (e, stack) {
      Logger.error(
        'Error fetching installed apps',
        tag: 'InstalledAppsService',
        error: e,
        stackTrace: stack,
      );
    } finally {
      isSyncing.value = false;
    }
  }

  /// Sync installed apps to Firestore
  Future<void> _syncToFirestore(
    String userId,
    List<InstalledAppModel> apps,
  ) async {
    try {
      final batch = _firestore.batch();
      final collectionRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('installedApps');

      // Get existing apps to detect uninstalls
      final existingAppsSnapshot = await collectionRef.get();
      final existingPackages =
          existingAppsSnapshot.docs.map((doc) => doc.id).toSet();

      final currentPackages = apps.map((app) => app.packageName).toSet();

      // Add or update currently installed apps
      for (final app in apps) {
        final docRef = collectionRef.doc(app.packageName);
        batch.set(docRef, {
          ...app.toMap(),
          'installedAt': FieldValue.serverTimestamp(),
          'lastSeen': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      // Mark uninstalled apps
      final uninstalledPackages = existingPackages.difference(currentPackages);
      for (final packageName in uninstalledPackages) {
        final docRef = collectionRef.doc(packageName);
        batch.update(docRef, {
          'isInstalled': false,
          'uninstalledAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      Logger.success(
        'Synced ${apps.length} installed apps to Firestore',
        tag: 'InstalledAppsService',
      );

      if (uninstalledPackages.isNotEmpty) {
        Logger.info(
          'Marked ${uninstalledPackages.length} apps as uninstalled',
          tag: 'InstalledAppsService',
        );
      }
    } catch (e, stack) {
      Logger.error(
        'Error syncing installed apps to Firestore',
        tag: 'InstalledAppsService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Get app by package name
  InstalledAppModel? getAppByPackage(String packageName) {
    try {
      return installedApps.firstWhere((app) => app.packageName == packageName);
    } catch (e) {
      return null;
    }
  }

  /// Check if app is installed
  bool isAppInstalled(String packageName) {
    return installedApps.any((app) => app.packageName == packageName);
  }
}
