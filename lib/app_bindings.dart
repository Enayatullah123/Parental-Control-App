import 'package:get/get.dart';
import 'package:parental_control_app/services/native_bridge.dart';
import 'package:parental_control_app/services/log_service.dart';
import 'package:parental_control_app/services/sync_service.dart';
import 'package:parental_control_app/services/notification_service.dart';
import 'package:parental_control_app/services/user_service.dart';
import 'package:parental_control_app/services/app_usage_service.dart';
import 'package:parental_control_app/controllers/monitoring_controller.dart';
import 'package:parental_control_app/services/child_data_service.dart';
import 'package:parental_control_app/controllers/child_selector_controller.dart';
import 'package:parental_control_app/controllers/parent_alerts_controller.dart';
import 'package:parental_control_app/controllers/parent_controller.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    // App-wide services would be registered here, e.g. AuthService, LogService.
    // Get.put(AuthService(), permanent: true);
    Get.put<NativeBridge>(NativeBridge(), permanent: true);
    Get.put<LogService>(LogService(), permanent: true);
    Get.put<SyncService>(
      SyncService(logService: Get.find<LogService>()),
      permanent: true,
    );
    Get.put<UserService>(UserService(), permanent: true);
    Get.put<NotificationService>(NotificationService(), permanent: true);
    Get.put<AppUsageService>(AppUsageService(), permanent: true);
    Get.put<MonitoringController>(
      MonitoringController(
        nativeBridge: Get.find<NativeBridge>(),
        logService: Get.find<LogService>(),
      ),
      permanent: true,
    );

    // Parent-specific services
    Get.put<ChildDataService>(ChildDataService(), permanent: true);
    Get.put(ChildSelectorController(), permanent: true); // Modified line
    Get.put(ParentAlertsController(), permanent: true); // Added line
    Get.lazyPut(() => ParentController(userService: Get.find())); // Added line
  }
}
