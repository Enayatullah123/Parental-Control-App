import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/core/constants.dart';
import 'package:parental_control_app/models/call_log_model.dart';
import 'package:parental_control_app/models/sms_log_model.dart';

class LogController extends GetxController {
  final RxList<CallLogModel> callLogs = <CallLogModel>[].obs;
  final RxList<SmsLogModel> smsLogs = <SmsLogModel>[].obs;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _callSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _smsSub;

  void startListening(String childUid) {
    _callSub?.cancel();
    _smsSub?.cancel();
    _callSub = FirebaseFirestore.instance
        .collection(FirestorePaths.users)
        .doc(childUid)
        .collection(FirestorePaths.callLogs)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen((QuerySnapshot<Map<String, dynamic>> snap) {
          callLogs.value =
              snap.docs
                  .map(
                    (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                        CallLogModel.fromJson(<String, dynamic>{
                          ...d.data(),
                          'id': d.id,
                        }),
                  )
                  .toList();
        });

    _smsSub = FirebaseFirestore.instance
        .collection(FirestorePaths.users)
        .doc(childUid)
        .collection(FirestorePaths.smsLogs)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen((QuerySnapshot<Map<String, dynamic>> snap) {
          smsLogs.value =
              snap.docs
                  .map(
                    (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                        SmsLogModel.fromJson(<String, dynamic>{
                          ...d.data(),
                          'id': d.id,
                        }),
                  )
                  .toList();
        });
  }

  @override
  void onClose() {
    _callSub?.cancel();
    _smsSub?.cancel();
    super.onClose();
  }
}
