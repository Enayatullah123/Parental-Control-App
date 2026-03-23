import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/controllers/child_selector_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LocationView extends StatefulWidget {
  const LocationView({super.key});

  @override
  State<LocationView> createState() => _LocationViewState();
}

class _LocationViewState extends State<LocationView> {
  GoogleMapController? _mapController;

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ChildSelectorController childSelector =
        Get.find<ChildSelectorController>();

    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final child = childSelector.selectedChild.value;
          return Text(child != null ? '${child.name}\'s Location' : 'Location');
        }),
      ),
      body: Obx(() {
        final selectedChild = childSelector.selectedChild.value;

        if (selectedChild == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.person_off_outlined,
                  size: 64,
                  color: AppTheme.textMuted,
                ),
                const SizedBox(height: 16),
                Text(
                  'No child selected',
                  style: AppTheme.darkTheme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Select a child from the parent dashboard',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ],
            ),
          );
        }

        return StreamBuilder<DocumentSnapshot>(
          stream:
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(selectedChild.uid)
                  .collection('location')
                  .doc('current')
                  .snapshots(),
          builder: (context, snapshot) {
            // Debug output
            print(
              'LocationView: Querying location for child UID: ${selectedChild.uid}',
            );
            print(
              'LocationView: Connection state: ${snapshot.connectionState}',
            );
            print('LocationView: Has data: ${snapshot.hasData}');
            if (snapshot.hasData) {
              print('LocationView: Document exists: ${snapshot.data!.exists}');
              if (snapshot.data!.exists) {
                print('LocationView: Document data: ${snapshot.data!.data()}');
              }
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 64,
                      color: AppTheme.error,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Error loading location',
                      style: AppTheme.darkTheme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      style: const TextStyle(color: AppTheme.textMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            if (!snapshot.hasData || !snapshot.data!.exists) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.location_off_outlined,
                      size: 64,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No location data available',
                      style: AppTheme.darkTheme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${selectedChild.name}\'s location will appear here once tracking starts',
                      style: const TextStyle(color: AppTheme.textMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            final data = snapshot.data!.data() as Map<String, dynamic>;
            final lat = data['lat'] as double? ?? 0.0;
            final lng = data['lng'] as double? ?? 0.0;
            final rawTimestamp = data['timestamp'];
            final timestamp =
                rawTimestamp is Timestamp
                    ? rawTimestamp
                    : rawTimestamp is int
                    ? Timestamp.fromMillisecondsSinceEpoch(rawTimestamp)
                    : null;
            final accuracy = data['accuracy'] as double?;
            final address = data['address'] as String?;

            final position = LatLng(lat, lng);
            final lastUpdated =
                timestamp != null
                    ? DateFormat(
                      'MMM dd, yyyy hh:mm a',
                    ).format(timestamp.toDate())
                    : 'Unknown';

            return Column(
              children: [
                // Map
                Expanded(
                  flex: 4,
                  child: FutureBuilder<DocumentSnapshot>(
                    future:
                        FirebaseFirestore.instance
                            .collection('users')
                            .doc(FirebaseAuth.instance.currentUser?.uid)
                            .get(),
                    builder: (context, parentSnapshot) {
                      LatLng? homeLocation;

                      if (parentSnapshot.hasData &&
                          parentSnapshot.data!.exists) {
                        try {
                          final parentData =
                              parentSnapshot.data!.data()
                                  as Map<String, dynamic>?;
                          if (parentData != null &&
                              parentData.containsKey('homeLocation')) {
                            final home =
                                parentData['homeLocation']
                                    as Map<String, dynamic>;
                            homeLocation = LatLng(
                              (home['latitude'] as num).toDouble(),
                              (home['longitude'] as num).toDouble(),
                            );
                          }
                        } catch (e) {
                          print('Error parsing home location: $e');
                        }
                      }

                      final markers = <Marker>{
                        Marker(
                          markerId: MarkerId(selectedChild.uid),
                          position: position,
                          infoWindow: InfoWindow(
                            title: selectedChild.name,
                            snippet: address ?? 'Current Location',
                          ),
                          icon: BitmapDescriptor.defaultMarkerWithHue(
                            BitmapDescriptor.hueBlue,
                          ),
                        ),
                        if (homeLocation != null)
                          Marker(
                            markerId: const MarkerId('home'),
                            position: homeLocation,
                            infoWindow: const InfoWindow(
                              title: 'Home',
                              snippet: 'Safe Zone',
                            ),
                            icon: BitmapDescriptor.defaultMarkerWithHue(
                              BitmapDescriptor.hueGreen,
                            ),
                          ),
                      };

                      final circles =
                          homeLocation != null
                              ? <Circle>{
                                Circle(
                                  circleId: const CircleId('geofence'),
                                  center: homeLocation,
                                  radius: 500,
                                  fillColor: Colors.green.withOpacity(0.1),
                                  strokeColor: Colors.green,
                                  strokeWidth: 2,
                                ),
                              }
                              : <Circle>{};

                      return GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: position,
                          zoom: 15,
                        ),
                        markers: markers,
                        circles: circles,
                        onMapCreated: (controller) {
                          _mapController = controller;
                        },
                        myLocationButtonEnabled: false,
                        zoomControlsEnabled: true,
                        mapToolbarEnabled: false,
                      );
                    },
                  ),
                ),

                // Location Info
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: AppTheme.cardBg,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBlue.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.location_on,
                              color: AppTheme.primaryBlue,
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selectedChild.name,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Last updated: $lastUpdated',
                                  style: const TextStyle(
                                    color: AppTheme.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              _mapController?.animateCamera(
                                CameraUpdate.newLatLngZoom(position, 15),
                              );
                            },
                            icon: const Icon(
                              Icons.my_location,
                              color: AppTheme.primaryBlue,
                            ),
                            tooltip: 'Center on location',
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Set Home Location Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            // Use current child location as home
                            final confirm = await Get.dialog<bool>(
                              AlertDialog(
                                backgroundColor: AppTheme.cardBg,
                                title: const Text(
                                  'Set Home Location',
                                  style: TextStyle(color: AppTheme.textPrimary),
                                ),
                                content: Text(
                                  'Set current location (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}) as your home location for geofencing?',
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Get.back(result: false),
                                    child: const Text('Cancel'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => Get.back(result: true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.primaryPurple,
                                    ),
                                    child: const Text('Set as Home'),
                                  ),
                                ],
                              ),
                            );

                            if (confirm == true) {
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(FirebaseAuth.instance.currentUser?.uid)
                                  .set({
                                    'homeLocation': {
                                      'latitude': position.latitude,
                                      'longitude': position.longitude,
                                    },
                                  }, SetOptions(merge: true));

                              Get.snackbar(
                                'Success',
                                'Home location set successfully',
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: AppTheme.success,
                                colorText: Colors.white,
                              );
                            }
                          },
                          icon: const Icon(Icons.home),
                          label: const Text('Set Current Location as Home'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryPurple,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Coordinates
                      _InfoRow(
                        icon: Icons.place,
                        label: 'Coordinates',
                        value:
                            '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}',
                      ),

                      if (address != null) ...[
                        const SizedBox(height: 12),
                        _InfoRow(
                          icon: Icons.location_city,
                          label: 'Address',
                          value: address,
                        ),
                      ],

                      if (accuracy != null) ...[
                        const SizedBox(height: 12),
                        _InfoRow(
                          icon: Icons.gps_fixed,
                          label: 'Accuracy',
                          value: '±${accuracy.toStringAsFixed(0)}m',
                        ),
                      ],

                      const SizedBox(height: 20),
                      const Divider(color: Colors.white10),
                      const SizedBox(height: 10),

                      const Text(
                        'Location History',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Location Logs List
                      SizedBox(
                        height: 200,
                        child: StreamBuilder<QuerySnapshot>(
                          stream:
                              FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(selectedChild.uid)
                                  .collection('location_logs')
                                  .orderBy('timestamp', descending: true)
                                  .limit(20)
                                  .snapshots(),
                          builder: (context, logSnapshot) {
                            if (logSnapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            if (!logSnapshot.hasData ||
                                logSnapshot.data!.docs.isEmpty) {
                              return const Center(
                                child: Text(
                                  'No location history yet',
                                  style: TextStyle(color: AppTheme.textMuted),
                                ),
                              );
                            }

                            final logs = logSnapshot.data!.docs;

                            return ListView.builder(
                              itemCount: logs.length,
                              itemBuilder: (context, index) {
                                final logData =
                                    logs[index].data() as Map<String, dynamic>;
                                final logLat = logData['latitude'] as double;
                                final logLng = logData['longitude'] as double;
                                final logTimestamp = logData['timestamp'];

                                final logTime =
                                    logTimestamp is Timestamp
                                        ? logTimestamp.toDate()
                                        : DateTime.fromMillisecondsSinceEpoch(
                                          logTimestamp as int,
                                        );

                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.history,
                                    color: AppTheme.textSecondary,
                                    size: 20,
                                  ),
                                  title: Text(
                                    DateFormat(
                                      'MMM dd, hh:mm a',
                                    ).format(logTime),
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 14,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${logLat.toStringAsFixed(4)}, ${logLng.toStringAsFixed(4)}',
                                    style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(
                                      Icons.map,
                                      color: AppTheme.primaryPurple,
                                    ),
                                    onPressed: () {
                                      _mapController?.animateCamera(
                                        CameraUpdate.newLatLngZoom(
                                          LatLng(logLat, logLng),
                                          16,
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      }),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppTheme.textMuted, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
