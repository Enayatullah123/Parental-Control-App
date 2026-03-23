import 'dart:async';
import 'package:get/get.dart';
import 'package:parental_control_app/services/log_service.dart';
import 'package:parental_control_app/services/offline_queue_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class SyncService extends GetxService {
  final LogService logService;
  final OfflineQueueService queueService = Get.put(OfflineQueueService());

  SyncService({required this.logService});

  Timer? _timer;
  String? _appVersion;
  StreamSubscription? _connectivitySubscription;

  @override
  void onInit() {
    super.onInit();
    _initPackageInfo();
    _initConnectivityMonitoring();
    _heartbeat();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) async {
      await logService.init();
      await _heartbeat();
    });
  }

  Future<void> _initPackageInfo() async {
    try {
      final PackageInfo packageInfo = await PackageInfo.fromPlatform();
      _appVersion = packageInfo.version;
    } catch (e) {
      print('Error getting package info: $e');
    }
  }

  void _initConnectivityMonitoring() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      result,
    ) {
      if (result != ConnectivityResult.none) {
        queueService.processPendingOperations();
      }
    });
  }

  @override
  void onClose() {
    _timer?.cancel();
    _connectivitySubscription?.cancel();
    super.onClose();
  }

  Future<void> _heartbeat() async {
    final fb.User? user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        <String, dynamic>{
          'status': <String, dynamic>{
            'lastSeen': DateTime.now().millisecondsSinceEpoch,
            'isInstalled': true,
            'appVersion': _appVersion,
          },
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      // Queue for later if offline
      await queueService.queueOperation('heartbeat', {
        'status': {
          'lastSeen': DateTime.now().millisecondsSinceEpoch,
          'isInstalled': true,
          'appVersion': _appVersion,
        },
      });
    }
  }
}
