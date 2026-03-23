import 'dart:async';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:parental_control_app/controllers/child_selector_controller.dart';
import 'package:parental_control_app/utils/logger.dart';

class ParentAlertsController extends GetxController {
  final ChildSelectorController _childSelector =
      Get.find<ChildSelectorController>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final RxList<Map<String, dynamic>> activeAlerts =
      <Map<String, dynamic>>[].obs;
  final Map<String, StreamSubscription> _subscriptions = {};
  final Map<String, List<Map<String, dynamic>>> _alertsByChild = {};

  @override
  void onInit() {
    super.onInit();
    // Listen for changes in the list of children
    ever(_childSelector.children, (_) => _setupAlertsListeners());
    // Initial setup if children are already loaded
    if (_childSelector.children.isNotEmpty) {
      _setupAlertsListeners();
    }
  }

  void _setupAlertsListeners() {
    // Cancel existing subscriptions
    for (var sub in _subscriptions.values) {
      sub.cancel();
    }
    _subscriptions.clear();
    _alertsByChild.clear();

    Logger.info(
      'Setting up alert listeners for ${_childSelector.children.length} children',
      tag: 'ParentAlertsController',
    );

    for (var child in _childSelector.children) {
      _subscriptions[child.uid] = _firestore
          .collection('users')
          .doc(child.uid)
          .collection('alerts')
          .orderBy('timestamp', descending: true)
          .limit(20)
          .snapshots()
          .listen(
            (snapshot) {
              final alerts =
                  snapshot.docs.map((doc) {
                    return {
                      'id': doc.id,
                      'childId': child.uid,
                      'childName': child.name,
                      ...doc.data(),
                    };
                  }).toList();

              _alertsByChild[child.uid] = alerts;
              _updateActiveAlerts();
            },
            onError: (e) {
              Logger.error(
                'Error listening to alerts for ${child.name}',
                tag: 'ParentAlertsController',
                error: e,
              );
            },
          );
    }
  }

  void _updateActiveAlerts() {
    final allAlerts = _alertsByChild.values.expand((x) => x).toList();
    // Sort by timestamp descending
    allAlerts.sort((a, b) {
      int t1 = 0;
      int t2 = 0;

      if (a['timestamp'] is Timestamp) {
        t1 = (a['timestamp'] as Timestamp).millisecondsSinceEpoch;
      } else if (a['timestamp'] is int) {
        t1 = a['timestamp'] as int;
      }

      if (b['timestamp'] is Timestamp) {
        t2 = (b['timestamp'] as Timestamp).millisecondsSinceEpoch;
      } else if (b['timestamp'] is int) {
        t2 = b['timestamp'] as int;
      }

      return t2.compareTo(t1);
    });
    activeAlerts.value = allAlerts;

    // Check for active SOS
    final sosAlerts =
        allAlerts
            .where(
              (a) =>
                  a['type'] == 'SOS' &&
                  (a['status'] == 'active' || a['read'] == false),
            )
            .toList();
    if (sosAlerts.isNotEmpty) {
      Logger.info(
        'Found ${sosAlerts.length} active SOS alerts',
        tag: 'ParentAlertsController',
      );
    }
  }

  Future<void> markAsRead(String alertId, String childId) async {
    try {
      await _firestore
          .collection('users')
          .doc(childId)
          .collection('alerts')
          .doc(alertId)
          .update({'read': true});
    } catch (e) {
      Logger.error(
        'Error marking alert as read',
        tag: 'ParentAlertsController',
        error: e,
      );
    }
  }

  int get unreadCount => activeAlerts.where((a) => a['read'] != true).length;

  @override
  void onClose() {
    for (var sub in _subscriptions.values) {
      sub.cancel();
    }
    super.onClose();
  }
}
