import 'dart:ui';

import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:parental_control_app/services/location_service.dart';
import 'package:parental_control_app/services/alert_service.dart';
import 'package:parental_control_app/utils/logger.dart';

class SosService extends GetxService {
  final LocationService _locationService = Get.find<LocationService>();
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  Future<void> triggerSos() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // 1. Get current location
      final position = _locationService.currentLocation.value;

      // 2. Create SOS alert in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('alerts')
          .add({
            'type': 'SOS',
            'timestamp': DateTime.now().millisecondsSinceEpoch,
            'location':
                position != null
                    ? {
                      'latitude': position.latitude,
                      'longitude': position.longitude,
                    }
                    : null,
            'status': 'active',
          });

      // 3. Update user status to indicate SOS
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'status': {
          'sosActive': true,
          'lastSosTimestamp': DateTime.now().millisecondsSinceEpoch,
        },
      }, SetOptions(merge: true));

      // 4. Send FCM push notification to parent
      final alertService = Get.find<AlertService>();
      await alertService.sendAlert(
        title: '🚨 SOS Alert!',
        body: 'Your child has sent an emergency SOS alert',
        type: 'sos',
        data:
            position != null
                ? {
                  'latitude': position.latitude.toString(),
                  'longitude': position.longitude.toString(),
                }
                : {},
      );

      // 5. Send local notification (as fallback)
      await _sendSosNotification();

      Logger.success('SOS alert sent successfully', tag: 'SosService');

      Get.snackbar(
        'SOS Sent',
        'Emergency alert sent to your parent!',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e, stack) {
      Logger.error(
        'Error sending SOS',
        tag: 'SosService',
        error: e,
        stackTrace: stack,
      );
      Get.snackbar(
        'Error',
        'Failed to send SOS. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> _sendSosNotification() async {
    try {
      await _localNotifications.show(
        888,
        'SOS Alert Sent',
        'Emergency notification has been sent to your parent',
        NotificationDetails(
          android: AndroidNotificationDetails(
            'sos_channel',
            'SOS Notifications',
            importance: Importance.max,
            priority: Priority.high,
            color: Color.fromARGB(255, 255, 0, 0),
          ),
        ),
      );
    } catch (e, stack) {
      Logger.error(
        'Error sending SOS notification',
        tag: 'SosService',
        error: e,
        stackTrace: stack,
      );
    }
  }
}
