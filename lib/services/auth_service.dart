import 'package:firebase_auth/firebase_auth.dart' as fb;

import 'package:get/get.dart';
import 'package:parental_control_app/services/notification_service.dart';

class AuthService {
  final fb.FirebaseAuth _auth = fb.FirebaseAuth.instance;

  fb.User? get currentUser => _auth.currentUser;

  Stream<fb.User?> authStateChanges() => _auth.authStateChanges();

  Future<fb.UserCredential> signUpWithEmail(
    String email,
    String password,
  ) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _registerToken();
    return cred;
  }

  Future<fb.UserCredential> signInWithEmail(
    String email,
    String password,
  ) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _registerToken();
    return cred;
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> _registerToken() async {
    try {
      if (Get.isRegistered<NotificationService>()) {
        await Get.find<NotificationService>().registerToken();
      } else {
        final service = Get.put(NotificationService());
        await service.init();
        await service.registerToken();
      }
    } catch (e) {
      print('Error registering token: $e');
    }
  }
}
