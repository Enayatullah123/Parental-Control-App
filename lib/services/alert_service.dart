import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:googleapis_auth/auth_io.dart' as auth;

class AlertService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static Map<String, dynamic> get _serviceAccount {
    final raw = const String.fromEnvironment(
      'FIREBASE_SERVICE_ACCOUNT_JSON',
      defaultValue: '',
    );
    if (raw.isEmpty) {
      throw StateError('FIREBASE_SERVICE_ACCOUNT_JSON is not configured.');
    }
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  static const String _projectId = 'parental-control-app-998a0';

  Future<void> sendAlert({
    required String title,
    required String body,
    required String
    type, // 'install', 'geofence', 'limit', 'sos', 'blocked_app', 'tamper'
    Map<String, dynamic>? data, // Optional additional data
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // Get parent ID
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final parentId = userDoc.data()?['parentId'] as String?;

      final alertData = {
        'title': title,
        'body': body,
        'type': type,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      };

      // Add additional data if provided
      if (data != null) {
        alertData['data'] = data;
      }

      // Save alert to child's collection
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('alerts')
          .add(alertData);

      // Send FCM notification to parent if linked
      if (parentId != null && parentId.isNotEmpty) {
        await _sendPushNotification(
          parentId: parentId,
          title: title,
          body: body,
          data: data ?? {},
        );
      }
    } catch (e) {
      print('Error sending alert: $e');
    }
  }

  Future<String> _getAccessToken() async {
    final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];

    final client = await auth.clientViaServiceAccount(
      auth.ServiceAccountCredentials.fromJson(_serviceAccount),
      scopes,
    );

    final credentials = await auth.obtainAccessCredentialsViaServiceAccount(
      auth.ServiceAccountCredentials.fromJson(_serviceAccount),
      scopes,
      client,
    );

    client.close();
    return credentials.accessToken.data;
  }

  Future<void> _sendPushNotification({
    required String parentId,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    try {
      // Get parent's FCM token
      final parentDoc =
          await _firestore.collection('users').doc(parentId).get();
      final fcmToken = parentDoc.data()?['fcmToken'] as String?;

      if (fcmToken == null || fcmToken.isEmpty) {
        print('Parent FCM token not found');
        return;
      }

      // Get OAuth2 access token
      final accessToken = await _getAccessToken();

      // FCM v1 API endpoint
      final url =
          'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send';

      // Prepare message payload
      final messagePayload = {
        'message': {
          'token': fcmToken,
          'notification': {'title': title, 'body': body},
          'data': data.map((key, value) => MapEntry(key, value.toString())),
          'android': {
            'priority': 'high',
            'notification': {
              'sound': 'default',
              'channelId': 'high_importance_channel',
            },
          },
        },
      };

      // Send notification
      final response = await http.post(
        Uri.parse(url),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
          HttpHeaders.authorizationHeader: 'Bearer $accessToken',
        },
        body: jsonEncode(messagePayload),
      );

      if (response.statusCode == 200) {
        print('FCM notification sent successfully');
      } else {
        print('Failed to send FCM notification: ${response.body}');
      }
    } catch (e) {
      print('Error sending push notification: $e');
    }
  }
}
