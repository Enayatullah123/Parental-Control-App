import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:parental_control_app/services/auth_service.dart';
import 'package:parental_control_app/services/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:parental_control_app/services/permission_service.dart';

class AuthController extends GetxController {
  final AuthService authService;
  final NotificationService _notifications = Get.find<NotificationService>();
  AuthController({required this.authService});

  final Rxn<fb.User> _user = Rxn<fb.User>();
  fb.User? get user => _user.value;

  final RxBool loading = false.obs;
  final RxString error = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _user.bindStream(authService.authStateChanges());
  }

  Future<void> signIn(String email, String password) async {
    try {
      loading.value = true;
      error.value = '';
      await authService.signInWithEmail(email, password);
      await _notifications.init();
      await _notifications.registerToken();
      await _routeAfterAuth();
    } catch (e) {
      error.value = e.toString();
    } finally {
      loading.value = false;
    }
  }

  Future<void> signUp(String email, String password, String displayName) async {
    try {
      loading.value = true;
      error.value = '';

      final userCred = await authService.signUpWithEmail(email, password);
      final fb.User? u = userCred.user;

      if (u != null) {
        // Save to Firestore
        await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
          'uid': u.uid,
          'email': u.email,
          'displayName': displayName,
          'role': null,
          'parentId': null,
          'childrenIds': [],
          'deviceId': null,
          'consent': {},
          'fcmToken': null,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      await _notifications.init();
      await _notifications.registerToken();
      await _routeAfterAuth();
    } catch (e) {
      error.value = e.toString();
    } finally {
      loading.value = false;
    }
  }

  Future<void> signOut() => authService.signOut();

  Future<void> _routeAfterAuth() async {
    final fb.User? u = authService.currentUser;
    if (u == null) return;
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await FirebaseFirestore
          .instance
          .collection('users')
          .doc(u.uid)
          .get(const GetOptions(source: Source.serverAndCache));
      final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
      final String? role = data['role'] as String?;
      if (role == 'parent') {
        Get.offAllNamed('/parent/home');
      } else if (role == 'child') {
        final String? parentId = data['parentId'] as String?;
        if (parentId != null && parentId.isNotEmpty) {
          // Check permissions before going to dashboard
          final hasPermissions =
              await Get.put(PermissionService()).checkAllPermissions();
          if (hasPermissions) {
            Get.offAllNamed('/child/monitoring');
          } else {
            Get.offAllNamed('/child/permissions');
          }
        } else {
          Get.offAllNamed('/child/permissions');
        }
      } else {
        Get.offAllNamed('/role');
      }
    } catch (_) {
      Get.offAllNamed('/role');
    }
  }
}
