import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OfflineQueueService extends GetxService {
  late Box<Map> _queueBox;
  final RxBool isSyncing = false.obs;

  @override
  Future<void> onInit() async {
    super.onInit();
    await _initHive();
    await processPendingOperations();
  }

  Future<void> _initHive() async {
    _queueBox = await Hive.openBox<Map>('offline_queue');
  }

  Future<void> queueOperation(String type, Map<String, dynamic> data) async {
    await _queueBox.add({
      'type': type,
      'data': data,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> processPendingOperations() async {
    if (isSyncing.value) return;
    isSyncing.value = true;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      for (var key in _queueBox.keys.toList()) {
        final operation = _queueBox.get(key);
        if (operation == null) continue;

        try {
          await _syncOperation(user.uid, operation);
          await _queueBox.delete(key);
        } catch (e) {
          print('Failed to sync operation: $e');
          // Keep in queue for next retry
        }
      }
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> _syncOperation(String uid, Map operation) async {
    final type = operation['type'];
    final data = operation['data'];

    switch (type) {
      case 'alert':
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('alerts')
            .add(data);
        break;
      case 'usage':
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('usage')
            .add(data);
        break;
      // Add more types as needed
    }
  }
}
