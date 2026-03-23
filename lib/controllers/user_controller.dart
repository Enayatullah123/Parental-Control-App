import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:parental_control_app/core/constants.dart';

class UserController extends GetxController {
  final RxnString role = RxnString();

  Future<void> loadRole() async {
    final fb.User? user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) {
      role.value = null;
      return;
    }
    final DocumentSnapshot<Map<String, dynamic>> doc =
        await FirebaseFirestore.instance
            .collection(FirestorePaths.users)
            .doc(user.uid)
            .get();
    role.value = (doc.data() ?? <String, dynamic>{})['role'] as String?;
  }
}
