import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:parental_control_app/core/constants.dart';

class UserService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> saveFcmToken(String token) async {
    final fb.User? user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await _db.collection(FirestorePaths.users).doc(user.uid).set(
      <String, dynamic>{'fcmToken': token},
      SetOptions(merge: true),
    );
  }

  Future<String> createInviteCode(String parentUid) async {
    final DocumentReference<Map<String, dynamic>> doc =
        _db.collection('invites').doc();
    await doc.set(<String, dynamic>{
      'parentUid': parentUid,
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt':
          DateTime.now().add(const Duration(hours: 24)).millisecondsSinceEpoch,
    });
    return doc.id;
  }

  Future<void> linkChildWithInvite(String inviteCode, String childUid) async {
    final DocumentReference<Map<String, dynamic>> inviteRef = _db
        .collection('invites')
        .doc(inviteCode);
    final DocumentSnapshot<Map<String, dynamic>> snap = await inviteRef.get();
    if (!snap.exists) {
      throw Exception('Invalid invite code');
    }
    final Map<String, dynamic> data = snap.data()!;
    final String parentUid = (data['parentUid'] as String);
    final int? expiresAt =
        data['expiresAt'] is int ? data['expiresAt'] as int : null;
    if (expiresAt != null &&
        DateTime.now().millisecondsSinceEpoch > expiresAt) {
      throw Exception('Invite code expired');
    }

    final WriteBatch batch = _db.batch();
    final DocumentReference<Map<String, dynamic>> childRef = _db
        .collection(FirestorePaths.users)
        .doc(childUid);
    final DocumentReference<Map<String, dynamic>> parentRef = _db
        .collection(FirestorePaths.users)
        .doc(parentUid);

    batch.set(childRef, <String, dynamic>{
      'parentId': parentUid,
    }, SetOptions(merge: true));
    batch.set(parentRef, <String, dynamic>{
      'childrenIds': FieldValue.arrayUnion(<String>[childUid]),
    }, SetOptions(merge: true));
    batch.delete(inviteRef);
    await batch.commit();
  }

  Future<void> setRole(String uid, String role) async {
    await _db.collection(FirestorePaths.users).doc(uid).set(<String, dynamic>{
      'uid': uid,
      'role': role,
    }, SetOptions(merge: true));
  }
}
