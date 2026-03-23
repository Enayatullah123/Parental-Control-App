import 'package:get/get.dart';
import 'package:parental_control_app/controllers/auth_controller.dart';
import 'package:parental_control_app/services/auth_service.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<AuthService>(AuthService(), permanent: true);
    Get.lazyPut<AuthController>(
      () => AuthController(authService: Get.find<AuthService>()),
    );
  }
}
