import 'package:get/get.dart';
import 'package:parental_control_app/controllers/parent_controller.dart';
import 'package:parental_control_app/services/user_service.dart';
import 'package:parental_control_app/services/pin_service.dart';

class ParentBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<UserService>(UserService(), permanent: true);
    Get.lazyPut<ParentController>(
      () => ParentController(userService: Get.find<UserService>()),
    );
    Get.lazyPut<PinService>(() => PinService());
  }
}
