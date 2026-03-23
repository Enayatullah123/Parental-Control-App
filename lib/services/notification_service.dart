import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:parental_control_app/services/screen_time_service.dart';
import 'package:parental_control_app/utils/logger.dart';

class NotificationService extends GetxService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void onInit() {
    super.onInit();
    init();
  }

  Future<void> init() async {
    // Initialize local notifications
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings settings = InitializationSettings(
      android: androidInit,
    );
    await _flutterLocalNotificationsPlugin.initialize(settings);

    // Request permission
    await _firebaseMessaging.requestPermission();

    // Foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _handleMessage(message);
    });

    // Background/Terminated messages
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    Logger.success(
      'Notification service initialized',
      tag: 'NotificationService',
    );
  }

  Future<void> registerToken() async {
    final String? token = await _firebaseMessaging.getToken();
    if (token != null) {
      try {
        // Get current user
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) {
          Logger.warning(
            'No user logged in, cannot save FCM token',
            tag: 'NotificationService',
          );
          return;
        }

        // Save token directly to Firestore
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'fcmToken': token,
          'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        Logger.success(
          'FCM token registered and saved: $token',
          tag: 'NotificationService',
        );
      } catch (e, stack) {
        Logger.error(
          'Error saving FCM token',
          tag: 'NotificationService',
          error: e,
          stackTrace: stack,
        );
      }
    } else {
      Logger.warning('FCM token is null', tag: 'NotificationService');
    }
  }

  void _handleMessage(RemoteMessage message) {
    if (message.data.containsKey('command')) {
      _executeCommand(message.data['command'], message.data);
    } else {
      _showNotification(message);
    }
  }

  Future<void> _executeCommand(
    String command,
    Map<String, dynamic> data,
  ) async {
    final ScreenTimeService screenTimeService =
        Get.isRegistered<ScreenTimeService>()
            ? Get.find<ScreenTimeService>()
            : Get.put(ScreenTimeService());

    Logger.log('Executing command: $command', tag: 'NotificationService');

    switch (command) {
      case 'LOCK_DEVICE':
        await screenTimeService.lockDevice();
        break;
      case 'UNLOCK_DEVICE':
        await screenTimeService.unlockDevice();
        break;
      case 'SOUND_ALARM':
        await _playSoundAlarm();
        break;
      case 'SEND_MESSAGE':
        final message = data['message'] ?? 'Message from parent';
        await _showMessageDialog(message);
        break;
    }
  }

  Future<void> _playSoundAlarm() async {
    try {
      // Play a loud notification sound
      await _audioPlayer.play(AssetSource('sounds/alarm.mp3'));

      // Show notification
      await _flutterLocalNotificationsPlugin.show(
        999,
        'Alarm',
        'Parent has triggered an alarm on your device',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'alarm_channel',
            'Alarm Notifications',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
          ),
        ),
      );
      Logger.success('Sound alarm played', tag: 'NotificationService');
    } catch (e, stack) {
      Logger.error(
        'Error playing alarm',
        tag: 'NotificationService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<void> _showMessageDialog(String message) async {
    try {
      await Get.dialog(
        AlertDialog(
          title: const Text('Message from Parent'),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Get.back(), child: const Text('OK')),
          ],
        ),
        barrierDismissible: false,
      );
      Logger.success('Message dialog shown', tag: 'NotificationService');
    } catch (e, stack) {
      Logger.error(
        'Error showing message dialog',
        tag: 'NotificationService',
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<void> _showNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'high_importance_channel',
          'High Importance Notifications',
          importance: Importance.max,
          priority: Priority.high,
        );
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _flutterLocalNotificationsPlugin.show(
      0,
      message.notification?.title,
      message.notification?.body,
      platformChannelSpecifics,
    );
  }

  @override
  void onClose() {
    _audioPlayer.dispose();
    super.onClose();
  }
}

// Top-level function for background handling
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  Logger.log(
    "Background message: ${message.messageId}",
    tag: 'NotificationService',
  );
}
