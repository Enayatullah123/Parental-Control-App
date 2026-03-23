import 'package:get/get.dart';
import 'package:parental_control_app/controllers/monitoring_controller.dart';
import 'package:parental_control_app/services/native_bridge.dart';
import 'package:parental_control_app/services/log_service.dart';

class MonitoringBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MonitoringController>(
      () => MonitoringController(
        nativeBridge: Get.find<NativeBridge>(),
        logService: Get.find<LogService>(),
      ),
    );
  }
}
