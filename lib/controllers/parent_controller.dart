import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:parental_control_app/services/user_service.dart';

class ParentController extends GetxController {
  final UserService userService;
  ParentController({required this.userService});

  final RxString inviteCode = ''.obs;
  final RxBool loading = false.obs;
  final RxString error = ''.obs;

  Future<void> createInvite() async {
    try {
      loading.value = true;
      error.value = '';
      final fb.User? user = fb.FirebaseAuth.instance.currentUser;
      if (user == null) {
        error.value = 'Not authenticated';
        return;
      }
      inviteCode.value = await userService.createInviteCode(user.uid);
    } catch (e) {
      error.value = e.toString();
    } finally {
      loading.value = false;
    }
  }
}
