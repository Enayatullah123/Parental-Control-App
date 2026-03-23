import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';

class LinkingController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final RxString inviteCode = ''.obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  Future<void> generateInviteCode() async {
    isLoading.value = true;
    error.value = '';

    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      // Generate 6-digit code
      final code = _generateCode();

      // Add timeout to prevent infinite loading on network issues
      await Future.any([
        Future.wait([
          // Ensure parent user document exists with correct role
          _firestore.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'email': user.email,
            'role': 'parent',
            'childrenIds': FieldValue.arrayUnion(
              [],
            ), // Initialize if doesn't exist
          }, SetOptions(merge: true)),

          // Store code in Firestore with expiration
          _firestore.collection('invite_codes').doc(code).set({
            'parentId': user.uid,
            'parentEmail': user.email,
            'createdAt': FieldValue.serverTimestamp(),
            'expiresAt':
                DateTime.now()
                    .add(const Duration(hours: 24))
                    .millisecondsSinceEpoch,
            'used': false,
          }),
        ]),
        Future.delayed(const Duration(seconds: 10)).then((_) {
          throw 'Connection timeout. Please check your internet connection.';
        }),
      ]);

      inviteCode.value = code;
    } catch (e) {
      error.value = e.toString().replaceAll('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> redeemInviteCode(String code) async {
    isLoading.value = true;
    error.value = '';

    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      // Add timeout to prevent infinite loading on network issues
      await Future.any([
        _performRedemption(user, code),
        Future.delayed(const Duration(seconds: 10)).then((_) {
          throw 'Connection timeout. Please check your internet connection.';
        }),
      ]);

      return true;
    } catch (e) {
      error.value = e.toString().replaceAll('Exception: ', '');
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _performRedemption(User user, String code) async {
    // Validate code
    final codeDoc = await _firestore.collection('invite_codes').doc(code).get();

    if (!codeDoc.exists) {
      throw 'Invalid invite code';
    }

    final data = codeDoc.data()!;
    if (data['used'] == true) {
      throw 'This code has already been used';
    }

    final expiresAt = data['expiresAt'] as int;
    if (DateTime.now().millisecondsSinceEpoch > expiresAt) {
      throw 'This code has expired';
    }

    final parentId = data['parentId'] as String;

    // Prevent self-linking
    if (parentId == user.uid) {
      throw 'You cannot link to yourself';
    }

    // Use set with merge to create or update child user document
    await _firestore.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'email': user.email,
      'parentId': parentId,
      'role': 'child',
      'linkedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Add child to parent's children list (create parent doc if doesn't exist)
    await _firestore.collection('users').doc(parentId).set({
      'uid': parentId,
      'childrenIds': FieldValue.arrayUnion([user.uid]),
    }, SetOptions(merge: true));

    // Mark code as used
    await _firestore.collection('invite_codes').doc(code).update({
      'used': true,
      'usedBy': user.uid,
      'usedByEmail': user.email,
      'usedAt': FieldValue.serverTimestamp(),
    });
  }

  String _generateCode() {
    final random = Random();
    return (100000 + random.nextInt(900000)).toString();
  }

  @override
  void onClose() {
    // Clear any sensitive data
    inviteCode.value = '';
    error.value = '';
    super.onClose();
  }
}
