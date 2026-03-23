import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:parental_control_app/views/child/app_block_overlay.dart';
import 'package:parental_control_app/utils/logger.dart';

class ForegroundServiceChannel extends GetxService {
  static const platform = MethodChannel(
    'com.example.parental_control_app/foreground',
  );

  @override
  void onInit() {
    super.onInit();
    if (!kIsWeb) {
      _setupMethodCallHandler();
    }
  }

  void _setupMethodCallHandler() {
    platform.setMethodCallHandler((call) async {
      if (call.method == 'showBlockingOverlay') {
        final packageName = call.arguments['packageName'] as String?;
        if (packageName != null) {
          _showBlockingOverlay(packageName);
        }
      }
    });
  }

  void _showBlockingOverlay(String packageName) {
    Logger.log(
      'Showing blocking overlay for: $packageName',
      tag: 'ForegroundServiceChannel',
    );

    // Extract app name from package name (simple approach)
    final appName = packageName.split('.').last.capitalize ?? packageName;

    // Show full-screen blocking overlay using Get.to for better reliability
    // when launching from background
    Get.to(
      () => AppBlockOverlay(packageName: packageName, appName: appName),
      opaque: false,
      fullscreenDialog: true,
      popGesture: false,
      transition: Transition.noTransition,
    );
  }

  Future<void> startMonitoringService() async {
    if (kIsWeb) return;
    try {
      await platform.invokeMethod('startService');
    } catch (e) {
      Logger.error('Error starting foreground service', error: e);
    }
  }

  Future<void> stopMonitoringService() async {
    if (kIsWeb) return;
    try {
      await platform.invokeMethod('stopService');
    } catch (e) {
      Logger.error('Error stopping foreground service', error: e);
    }
  }

  Future<bool> isServiceRunning() async {
    if (kIsWeb) return false;
    try {
      return await platform.invokeMethod('isServiceRunning');
    } catch (e) {
      Logger.error('Error checking service status', error: e);
      return false;
    }
  }

  Future<void> openAccessibilitySettings() async {
    if (kIsWeb) return;
    try {
      await platform.invokeMethod('openAccessibilitySettings');
    } catch (e) {
      Logger.error('Error opening accessibility settings', error: e);
    }
  }

  Future<void> updateBlockedApps(List<String> packageNames) async {
    if (kIsWeb) return;
    try {
      await platform.invokeMethod('updateBlockedApps', {
        'packages': packageNames,
      });
      Logger.log(
        'Updated ${packageNames.length} blocked apps in native',
        tag: 'ForegroundServiceChannel',
      );
    } catch (e) {
      Logger.error('Error updating blocked apps', error: e);
    }
  }
}
