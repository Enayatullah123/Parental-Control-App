import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parental_control_app/services/alert_service.dart';

class LocationService extends GetxService {
  final Rx<Position?> currentLocation = Rx<Position?>(null);
  final RxString address = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _initLocation();
  }

  Future<void> _initLocation() async {
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Request user to enable location services
        print('Location services are disabled. Please enable them.');
        // Open location settings
        await Geolocator.openLocationSettings();
        // Wait and check again
        await Future.delayed(const Duration(seconds: 2));
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          print('Location services still disabled after prompt');
          return;
        }
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('Location permissions are denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print(
          'Location permissions are permanently denied, we cannot request permissions.',
        );
        await Geolocator.openAppSettings();
        return;
      }

      // Start listening
      Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen(
        (Position position) {
          currentLocation.value = position;
          _updateLocationToFirestore(position);
        },
        onError: (e) {
          print('Location stream error: $e');
        },
      );

      // Log initial location immediately
      await logCurrentLocation();
    } catch (e) {
      print('Error initializing location service: $e');
    }
  }

  final AlertService _alertService = Get.put(AlertService());

  Future<void> _updateLocationToFirestore(Position position) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Write to location/current subcollection to match LocationView
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('location')
          .doc('current')
          .set({
            'lat': position.latitude,
            'lng': position.longitude,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
            'accuracy': position.accuracy,
          });

      // Check geofence against parent's home location
      await _checkGeofence(position);
    }
  }

  Future<void> _checkGeofence(Position position) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Get child's parent info
      final childDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

      if (!childDoc.exists) return;

      final childData = childDoc.data() as Map<String, dynamic>;
      final parentId = childData['parentId'] as String?;

      if (parentId == null) return;

      // Get parent's home location
      final parentDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(parentId)
              .get();

      if (!parentDoc.exists) return;

      final parentData = parentDoc.data() as Map<String, dynamic>;
      if (!parentData.containsKey('homeLocation')) return;

      final homeLocation = parentData['homeLocation'] as Map<String, dynamic>;
      final homeLat = homeLocation['latitude'] as double;
      final homeLng = homeLocation['longitude'] as double;

      // Calculate distance from home
      final distanceInMeters = Geolocator.distanceBetween(
        homeLat,
        homeLng,
        position.latitude,
        position.longitude,
      );

      // Alert if child is more than 500 meters from home
      if (distanceInMeters > 500) {
        _alertService.sendAlert(
          title: 'Geofence Alert',
          body:
              'Child is ${(distanceInMeters / 1000).toStringAsFixed(2)} km away from home.',
          type: 'geofence',
          data: {
            'distance': distanceInMeters,
            'location': {
              'latitude': position.latitude,
              'longitude': position.longitude,
            },
          },
        );
      }
    } catch (e) {
      print('Error checking geofence: $e');
    }
  }

  Future<void> logCurrentLocation() async {
    try {
      Position? position = currentLocation.value;
      if (position == null) {
        if (kIsWeb) {
          position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.medium,
          );
        } else {
          position = await Geolocator.getLastKnownPosition();
        }
      }

      if (position == null) return;

      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('location_logs')
            .add({
              'latitude': position.latitude,
              'longitude': position.longitude,
              'timestamp': DateTime.now().millisecondsSinceEpoch,
              'accuracy': position.accuracy,
            });
      }
    } catch (e) {
      print('Error logging location: $e');
    }
  }
}
