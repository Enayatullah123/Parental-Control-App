import 'package:get/get.dart';
import 'package:parental_control_app/controllers/child_controller.dart';
import 'package:parental_control_app/services/user_service.dart';
import 'package:parental_control_app/services/pin_service.dart';

class ChildBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<UserService>(UserService(), permanent: true);
    Get.lazyPut<ChildController>(
      () => ChildController(userService: Get.find<UserService>()),
    );
    Get.lazyPut<PinService>(() => PinService());
  }
}
