import 'package:permission_handler/permission_handler.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/services/native_bridge.dart';

class PermissionService {
  final NativeBridge _nativeBridge = Get.put(NativeBridge());

  Future<Map<String, PermissionStatus>> requestChildPermissions() async {
    final Map<String, PermissionStatus> results = <String, PermissionStatus>{};
    final List<Permission> toRequest = <Permission>[
      Permission.notification,
      Permission.phone,
      Permission.location,
    ];
    for (final Permission p in toRequest) {
      final PermissionStatus status = await p.request();
      results[p.toString()] = status;
    }
    return results;
  }

  Future<bool> checkAllPermissions() async {
    // 1. Runtime Permissions
    final location = await Permission.location.isGranted;
    final notification = await Permission.notification.isGranted;
    final phone = await Permission.phone.isGranted;

    if (!location || !notification || !phone) return false;

    // 2. Special Permissions (Native Check)
    final usageStats = await _nativeBridge.checkPermission('usage_stats');
    final accessibility = await _nativeBridge.checkPermission('accessibility');
    final overlay = await _nativeBridge.checkPermission('overlay');
    final notificationListener = await _nativeBridge.checkPermission(
      'notification_listener',
    );
    final deviceAdmin = await _nativeBridge.isDeviceAdminActive();

    return usageStats &&
        accessibility &&
        overlay &&
        notificationListener &&
        deviceAdmin;
  }

  Future<Map<String, bool>> checkPermissionsDetailed() async {
    return {
      'Location': await Permission.location.isGranted,
      'Notification': await Permission.notification.isGranted,
      'Phone': await Permission.phone.isGranted,
      'Usage Access': await _nativeBridge.checkPermission('usage_stats'),
      'Accessibility': await _nativeBridge.checkPermission('accessibility'),
      'Overlay': await _nativeBridge.checkPermission('overlay'),
      'Notification Listener': await _nativeBridge.checkPermission(
        'notification_listener',
      ),
      'Uninstall Protection': await _nativeBridge.isDeviceAdminActive(),
    };
  }
}
