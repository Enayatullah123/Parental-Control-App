import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:parental_control_app/services/user_service.dart';

class ChildController extends GetxController {
  final UserService userService;
  ChildController({required this.userService});

  final RxBool loading = false.obs;
  final RxString error = ''.obs;
  final RxString success = ''.obs;

  Future<void> linkWithInvite(String inviteCode) async {
    try {
      loading.value = true;
      error.value = '';
      success.value = '';
      final fb.User? user = fb.FirebaseAuth.instance.currentUser;
      if (user == null) {
        error.value = 'Not authenticated';
        return;
      }
      await userService.linkChildWithInvite(inviteCode.trim(), user.uid);
      success.value = 'Linked successfully';
      // Navigate to monitoring flow after successful link
      Get.offAllNamed('/child/monitoring');
    } catch (e) {
      error.value = e.toString();
    } finally {
      loading.value = false;
    }
  }
}
