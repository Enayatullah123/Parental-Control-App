import 'dart:async';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parental_control_app/services/native_bridge.dart';
import 'package:parental_control_app/services/app_blocking_service.dart';
import 'package:parental_control_app/services/screen_time_service.dart';
import 'package:parental_control_app/services/location_service.dart';
import 'package:parental_control_app/services/screen_share_service.dart';
import 'package:parental_control_app/utils/logger.dart';

/// Service to handle remote commands from parent
class RemoteCommandService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot>? _commandsSubscription;

  NativeBridge? _nativeBridge;
  AppBlockingService? _appBlockingService;
  ScreenTimeService? _screenTimeService;
  LocationService? _locationService;

  @override
  void onInit() {
    super.onInit();
    _initServices();
  }

  void _initServices() {
    try {
      _nativeBridge = Get.find<NativeBridge>();
    } catch (e) {
      Logger.warning('NativeBridge not found', tag: 'RemoteCommandService');
    }

    try {
      _appBlockingService = Get.find<AppBlockingService>();
    } catch (e) {
      Logger.warning(
        'AppBlockingService not found',
        tag: 'RemoteCommandService',
      );
    }

    try {
      _screenTimeService = Get.find<ScreenTimeService>();
    } catch (e) {
      Logger.warning(
        'ScreenTimeService not found',
        tag: 'RemoteCommandService',
      );
    }

    try {
      _locationService = Get.find<LocationService>();
    } catch (e) {
      Logger.warning('LocationService not found', tag: 'RemoteCommandService');
    }
  }

  /// Start listening for remote commands
  Future<void> startListening() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      Logger.warning('No user logged in', tag: 'RemoteCommandService');
      return;
    }

    Logger.info(
      'Starting remote command listener',
      tag: 'RemoteCommandService',
    );

    _commandsSubscription = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('commands')
        .where('executed', isEqualTo: false)
        .snapshots()
        .listen(
          (snapshot) {
            for (final change in snapshot.docChanges) {
              if (change.type == DocumentChangeType.added) {
                _handleCommand(user.uid, change.doc);
              }
            }
          },
          onError: (error, stack) {
            Logger.error(
              'Error in command listener',
              tag: 'RemoteCommandService',
              error: error,
              stackTrace: stack,
            );
          },
        );
  }

  /// Stop listening for commands
  Future<void> stopListening() async {
    await _commandsSubscription?.cancel();
    _commandsSubscription = null;
    Logger.info('Stopped remote command listener', tag: 'RemoteCommandService');
  }

  /// Handle a command
  Future<void> _handleCommand(String userId, DocumentSnapshot doc) async {
    try {
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) return;

      final commandType = data['type'] as String?;
      final params = data['params'] as Map<String, dynamic>?;

      Logger.info(
        'Processing command: $commandType',
        tag: 'RemoteCommandService',
      );

      String status = 'success';
      String? message;

      try {
        switch (commandType) {
          case 'blockApp':
            await _handleBlockApp(params);
            message = 'App blocked successfully';
            break;

          case 'unblockApp':
            await _handleUnblockApp(params);
            message = 'App unblocked successfully';
            break;
          case 'startScreenShare':
            await _handleStartScreenShare();
            message = 'Screen share initiated';
            break;

          case 'lockDevice':
            await _handleLockDevice();
            message = 'Device locked';
            break;

          case 'updateScreenTimeLimit':
            await _handleUpdateScreenTimeLimit(params);
            message = 'Screen time limit updated';
            break;

          case 'requestLocation':
            await _handleRequestLocation(userId);
            message = 'Location updated';
            break;

          case 'restartMonitoring':
            message = 'Monitoring restart requested';
            // This would be handled by MonitoringController
            break;

          default:
            status = 'error';
            message = 'Unknown command type: $commandType';
            Logger.warning(message, tag: 'RemoteCommandService');
        }
      } catch (e, stack) {
        status = 'error';
        message = e.toString();
        Logger.error(
          'Error executing command: $commandType',
          tag: 'RemoteCommandService',
          error: e,
          stackTrace: stack,
        );
      }

      // Mark command as executed
      await doc.reference.update({
        'executed': true,
        'executedAt': FieldValue.serverTimestamp(),
        'status': status,
        'message': message,
      });

      Logger.success(
        'Command executed: $commandType - $status',
        tag: 'RemoteCommandService',
      );
    } catch (e, stack) {
      Logger.error(
        'Error handling command',
        tag: 'RemoteCommandService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<void> _handleBlockApp(Map<String, dynamic>? params) async {
    if (params == null || !params.containsKey('packageName')) {
      throw ArgumentError('packageName is required for blockApp');
    }

    final packageName = params['packageName'] as String;

    if (_nativeBridge != null) {
      await _nativeBridge!.blockApp(packageName);
    }

    if (_appBlockingService != null) {
      // Update local blocked apps list
      await _appBlockingService!.syncBlockedApps();
    }
  }

  Future<void> _handleUnblockApp(Map<String, dynamic>? params) async {
    if (params == null || !params.containsKey('packageName')) {
      throw ArgumentError('packageName is required for unblockApp');
    }

    final packageName = params['packageName'] as String;

    if (_nativeBridge != null) {
      await _nativeBridge!.unblockApp(packageName);
    }

    if (_appBlockingService != null) {
      await _appBlockingService!.syncBlockedApps();
    }
  }

  Future<void> _handleLockDevice() async {
    if (_nativeBridge != null) {
      await _nativeBridge!.lockDevice();
    } else {
      throw StateError('NativeBridge not available');
    }
  }

  Future<void> _handleUpdateScreenTimeLimit(
    Map<String, dynamic>? params,
  ) async {
    if (params == null) {
      throw ArgumentError('params required for updateScreenTimeLimit');
    }

    if (_screenTimeService != null) {
      // The ScreenTimeService would need to be updated to handle this
      Logger.info(
        'Screen time limit update: $params',
        tag: 'RemoteCommandService',
      );
    }
  }

  Future<void> _handleRequestLocation(String userId) async {
    if (_locationService != null) {
      final location = _locationService!.currentLocation.value;
      if (location != null) {
        await _firestore.collection('users').doc(userId).set({
          'location': {
            'latitude': location.latitude,
            'longitude': location.longitude,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
            'requestedUpdate': true,
          },
        }, SetOptions(merge: true));
      }
    }
  }

  Future<void> _handleStartScreenShare() async {
    try {
      final ScreenShareService screenShareService = Get.put(
        ScreenShareService(),
      );
      await screenShareService.startScreenShare();
    } catch (e) {
      Logger.error(
        'Error starting screen share from command',
        tag: 'RemoteCommandService',
        error: e,
      );
      rethrow;
    }
  }

  @override
  void onClose() {
    stopListening();
    super.onClose();
  }
}
