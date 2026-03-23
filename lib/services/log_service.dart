import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:hive/hive.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/core/constants.dart';
import 'package:parental_control_app/models/call_log_model.dart';
import 'package:parental_control_app/models/sms_log_model.dart';

class LogService extends GetxService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  Box<dynamic>? _box;

  final RxList<CallLogModel> callLogs = <CallLogModel>[].obs;
  final RxList<SmsLogModel> smsLogs = <SmsLogModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    _listenToLogs();
  }

  void _listenToLogs() {
    final user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Listen to call logs
    _db
        .collection(FirestorePaths.users)
        .doc(user.uid)
        .collection(FirestorePaths.callLogs)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .listen((snapshot) {
          callLogs.value =
              snapshot.docs
                  .map((doc) => CallLogModel.fromJson(doc.data()))
                  .toList();
        });

    // Listen to SMS logs
    _db
        .collection(FirestorePaths.users)
        .doc(user.uid)
        .collection(FirestorePaths.smsLogs)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .listen((snapshot) {
          smsLogs.value =
              snapshot.docs
                  .map((doc) => SmsLogModel.fromJson(doc.data()))
                  .toList();
        });
  }

  Future<void> init() async {
    _box ??= await Hive.openBox<dynamic>('pending_logs');
  }

  Future<void> addSmsLog(Map<String, dynamic> payload) async {
    await _queue('sms', payload);
    await _tryFlush();
  }

  Future<void> addCallLog(Map<String, dynamic> payload) async {
    await _queue('call', payload);
    await _tryFlush();
  }

  Future<void> _queue(String type, Map<String, dynamic> payload) async {
    await init();
    await _box!.add(<String, dynamic>{
      'type': type,
      'payload': payload,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'retries': 0,
    });
  }

  bool _isFlushing = false;

  Future<void> _tryFlush() async {
    if (_isFlushing) return;
    _isFlushing = true;

    try {
      final fb.User? user = fb.FirebaseAuth.instance.currentUser;
      if (user == null) return;

      if (_box == null || !_box!.isOpen) {
        await init();
      }

      if (_box!.isEmpty) return;

      final List<dynamic> keysToRemove = [];
      // Use toMap() to get a snapshot of keys and values, avoiding index issues
      final Map<dynamic, dynamic> entries = _box!.toMap();

      for (final entry in entries.entries) {
        final key = entry.key;
        final value = entry.value;

        if (value is Map) {
          final String type = value['type'] as String;
          final Map<String, dynamic> payload = Map<String, dynamic>.from(
            value['payload'] as Map,
          );

          try {
            if (type == 'sms') {
              await _db
                  .collection(FirestorePaths.users)
                  .doc(user.uid)
                  .collection(FirestorePaths.smsLogs)
                  .add(payload);
            } else if (type == 'call') {
              await _db
                  .collection(FirestorePaths.users)
                  .doc(user.uid)
                  .collection(FirestorePaths.callLogs)
                  .add(payload);
            }
            keysToRemove.add(key);
          } catch (e) {
            // Keep in box for retry
          }
        } else {
          // Invalid entry, remove it
          keysToRemove.add(key);
        }
      }

      if (keysToRemove.isNotEmpty) {
        await _box!.deleteAll(keysToRemove);
      }
    } catch (e) {
      // Log error if needed
    } finally {
      _isFlushing = false;
    }
  }
}
