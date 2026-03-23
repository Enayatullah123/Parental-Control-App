import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:parental_control_app/utils/logger.dart';

class SignalingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<String> createRoom(String userId) async {
    try {
      DocumentReference roomRef = _db.collection('rooms').doc(userId);

      // Clear existing room data
      await roomRef.delete();
      await roomRef.set({'createdAt': FieldValue.serverTimestamp()});

      return userId;
    } catch (e) {
      Logger.error('Error creating room', tag: 'SignalingService', error: e);
      rethrow;
    }
  }

  Future<void> joinRoom(String roomId) async {
    // For this app, the room ID is the child's UID
    // No specific join logic needed for Firestore, just listening
  }

  Stream<DocumentSnapshot> getRoomStream(String roomId) {
    return _db.collection('rooms').doc(roomId).snapshots();
  }

  Future<void> addCandidate(
    String roomId,
    Map<String, dynamic> candidate,
    String type,
  ) async {
    try {
      await _db
          .collection('rooms')
          .doc(roomId)
          .collection(type) // 'callerCandidates' or 'calleeCandidates'
          .add(candidate);
    } catch (e) {
      Logger.error('Error adding candidate', tag: 'SignalingService', error: e);
    }
  }

  Stream<QuerySnapshot> getCandidatesStream(String roomId, String type) {
    return _db.collection('rooms').doc(roomId).collection(type).snapshots();
  }

  Future<void> updateRoom(String roomId, Map<String, dynamic> data) async {
    await _db.collection('rooms').doc(roomId).update(data);
  }
}
