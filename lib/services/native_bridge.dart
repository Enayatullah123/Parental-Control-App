import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:parental_control_app/core/constants.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel(MethodChannels.native);

  final StreamController<Map<String, dynamic>> _smsController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _callController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _appOpenedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<String> _appBlockedController =
      StreamController<String>.broadcast();
  final StreamController<void> _adminDisableController =
      StreamController<void>.broadcast();

  Stream<Map<String, dynamic>> get onSmsCaptured => _smsController.stream;
  Stream<Map<String, dynamic>> get onCallCaptured => _callController.stream;
  Stream<Map<String, dynamic>> get onAppOpened => _appOpenedController.stream;
  Stream<String> get onAppBlocked => _appBlockedController.stream;
  Stream<void> get onAdminDisableRequested => _adminDisableController.stream;

  NativeBridge() {
    if (!kIsWeb) {
      _channel.setMethodCallHandler(_handler);
    }
  }

  Future<void> _handler(MethodCall call) async {
    if (call.method == 'smsCaptured') {
      _smsController.add(Map<String, dynamic>.from(call.arguments as Map));
    } else if (call.method == 'callCaptured') {
      _callController.add(Map<String, dynamic>.from(call.arguments as Map));
    } else if (call.method == 'appOpened') {
      _appOpenedController.add(
        Map<String, dynamic>.from(call.arguments as Map),
      );
    } else if (call.method == 'appBlocked') {
      _appBlockedController.add(call.arguments as String);
    } else if (call.method == 'onAdminDisableRequested') {
      _adminDisableController.add(null);
    }
  }

  Future<void> startMonitoring() async {
    if (kIsWeb) return;
    await _channel.invokeMethod('startMonitoring');
  }

  Future<void> stopMonitoring() async {
    if (kIsWeb) return;
    await _channel.invokeMethod('stopMonitoring');
  }

  Future<List<Map<String, dynamic>>> getUsageStats() async {
    if (kIsWeb) return <Map<String, dynamic>>[];
    final result = await _channel.invokeMethod('getUsageStats');
    return (result as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<List<Map<String, dynamic>>> getInstalledApps() async {
    if (kIsWeb) return <Map<String, dynamic>>[];
    final result = await _channel.invokeMethod('getInstalledApps');
    return (result as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> blockApp(String packageName) async {
    if (kIsWeb) return;
    await _channel.invokeMethod('blockApp', {'packageName': packageName});
  }

  Future<void> unblockApp(String packageName) async {
    if (kIsWeb) return;
    await _channel.invokeMethod('unblockApp', {'packageName': packageName});
  }

  Future<void> lockDevice() async {
    if (kIsWeb) return;
    await _channel.invokeMethod('lockDevice');
  }

  Future<bool> checkPermission(String permission) async {
    if (kIsWeb) return false;
    try {
      final bool? result = await _channel.invokeMethod<bool>(
        'checkPermission',
        {'permission': permission},
      );
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> requestDeviceAdmin() async {
    if (kIsWeb) return false;
    try {
      final bool? result = await _channel.invokeMethod<bool>(
        'requestDeviceAdmin',
      );
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> isDeviceAdminActive() async {
    if (kIsWeb) return false;
    try {
      final bool? result = await _channel.invokeMethod<bool>(
        'isDeviceAdminActive',
      );
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  void dispose() {
    _smsController.close();
    _callController.close();
    _appOpenedController.close();
    _appBlockedController.close();
    _adminDisableController.close();
  }
}
