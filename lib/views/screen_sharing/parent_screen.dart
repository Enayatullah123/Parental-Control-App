import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:parental_control_app/theme/app_theme.dart';

class ParentScreen extends StatefulWidget {
  const ParentScreen({super.key});

  @override
  _ParentScreenState createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen> {
  final db = FirebaseDatabase.instance.ref('screen_share');
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  RTCPeerConnection? _peerConnection;
  String _status = "Waiting for child to stream...";
  bool isConnected = false;
  StreamSubscription? _offerSubscription;
  StreamSubscription? _iceCandidateSubscription;
  Timer? _iceTimeoutTimer;
  static const Duration ICE_TIMEOUT = Duration(seconds: 20);

  @override
  void initState() {
    super.initState();
    _initializeConnection();
  }

  Future<void> _initializeConnection() async {
    try {
      await _remoteRenderer.initialize();
      await _checkNetwork();
      _listenForOffer();
    } catch (e) {
      print("Error initializing connection: $e");
      setState(() => _status = "Initialization error: $e");
    }
  }

  Future<void> _checkNetwork() async {
    var connectivityResult = await (Connectivity().checkConnectivity());
    if (connectivityResult == ConnectivityResult.none) {
      setState(() => _status = "No network connection");
      throw Exception("No network connection");
    }
    print("Network available: $connectivityResult");
  }

  Future<void> _listenForOffer() async {
    final String childId = Get.arguments?['childId'] ?? "";
    print("Listening for offers from childId: $childId");

    if (childId.isEmpty) {
      setState(() {
        _status = "No child ID provided.";
      });
      return;
    }

    _offerSubscription?.cancel();
    _offerSubscription = db.child(childId).child('offer').onValue.listen((event) async {
      if (event.snapshot.value != null && !isConnected) {
        setState(() {
          _status = "Offer received, setting up connection...";
        });

        try {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          if (!data.containsKey('sdp') || !data.containsKey('type')) {
            print("Invalid offer format");
            return;
          }
          final offer = RTCSessionDescription(data['sdp'], data['type']);

          Map<String, dynamic> configuration = {
            'iceServers': [
              {'urls': 'stun:stun.l.google.com:19302'},
              {'urls': 'stun:stun1.l.google.com:19302'},
              {'urls': 'stun:stun2.l.google.com:19302'},
              {
                'urls': [
                  'turn:openrelay.metered.ca:80',
                  'turn:openrelay.metered.ca:443',
                  'turn:openrelay.metered.ca:443?transport=tcp',
                ],
                'username': 'openrelayproject',
                'credential': 'openrelayproject',
              },
            ],
            'iceTransportPolicy': 'all',
            'sdpSemantics': 'unified-plan',
          };

          _peerConnection = await createPeerConnection(configuration);

          _peerConnection!.onTrack = (RTCTrackEvent event) {
            print("Track received: ${event.track.kind}");
            if (event.track.kind == 'video') {
              setState(() {
                _remoteRenderer.srcObject = event.streams[0];
                _status = "Video stream connected";
                isConnected = true;
              });
            }
          };

          _peerConnection!.onIceConnectionState = (RTCIceConnectionState state) {
            print("ICE Connection State: $state");
            setState(() => _status = "ICE: $state");
            if (state == RTCIceConnectionState.RTCIceConnectionStateFailed ||
                state == RTCIceConnectionState.RTCIceConnectionStateDisconnected) {
              if (!isConnected) {
                setState(() => _status = "Connection failed, retrying...");
                _restartConnection();
              }
            }
          };

          _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) async {
            try {
              print("ICE Candidate: ${candidate.candidate}, sdpMid: ${candidate.sdpMid}, sdpMLineIndex: ${candidate.sdpMLineIndex}");
              await db.child(childId).child('ice_parent').push().set({
                'candidate': candidate.candidate,
                'sdpMid': candidate.sdpMid,
                'sdpMLineIndex': candidate.sdpMLineIndex,
                'timestamp': DateTime.now().millisecondsSinceEpoch,
              });
            } catch (e) {
              print("Error sending ICE candidate: $e");
            }
          };

          await _peerConnection!.setRemoteDescription(offer);
          RTCSessionDescription answer = await _peerConnection!.createAnswer({
            'offerToReceiveAudio': false,
            'offerToReceiveVideo': true,
          });
          await _peerConnection!.setLocalDescription(answer);
          await db.child(childId).child('answer').set({
            'type': answer.type,
            'sdp': answer.sdp,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
          });

          _iceCandidateSubscription?.cancel();
          _iceCandidateSubscription = db.child(childId).child('ice_child').onChildAdded.listen((event) async {
            if (event.snapshot.value != null) {
              final data = Map<String, dynamic>.from(event.snapshot.value as Map);
              try {
                await _peerConnection!.addCandidate(
                  RTCIceCandidate(
                    data['candidate'],
                    data['sdpMid'],
                    data['sdpMLineIndex'],
                  ),
                );
                print("ICE candidate added successfully");
              } catch (e) {
                print("Error adding ICE candidate: $e");
              }
            }
          });

          // Start ICE timeout timer
          _iceTimeoutTimer?.cancel();
          _iceTimeoutTimer = Timer(ICE_TIMEOUT, () {
            if (_peerConnection!.iceConnectionState != RTCIceConnectionState.RTCIceConnectionStateConnected &&
                !isConnected) {
              print("ICE negotiation timed out");
              _restartConnection();
            }
          });

          setState(() {
            _status = "Connected, streaming...";
          });
        } catch (e) {
          setState(() {
            _status = "Connection error: $e";
          });
          print("Error during connection setup: $e");
        }
      }
    });
  }

  Future<void> _restartConnection() async {
    try {
      await _peerConnection?.close();
      _peerConnection = null;
      isConnected = false;
      setState(() => _status = "Restarting connection...");
      await _initializeConnection();
    } catch (e) {
      print("Restart connection error: $e");
      setState(() => _status = "Restart error: $e");
    }
  }

  Future<void> _sendStartStreamCommand() async {
    final String childId = Get.arguments?['childId'] ?? "";
    if (childId.isEmpty) {
      setState(() {
        _status = "No child ID provided for streaming";
      });
      return;
    }

    try {
      DataSnapshot snapshot = await db.child(childId).child('fcm_token').get();
      String? childToken = snapshot.value as String?;

      if (childToken != null) {
        await FirebaseMessaging.instance.sendMessage(
          to: childToken,
          data: {'command': 'start_stream'},
        );
        setState(() {
          _status = "Stream request sent to child device";
        });
      } else {
        setState(() {
          _status = "Child device token not found";
        });
      }
    } catch (e) {
      setState(() {
        _status = "Failed to send stream request: $e";
      });
      print("Error sending FCM message: $e");
    }
  }

  @override
  void dispose() {
    _offerSubscription?.cancel();
    _iceCandidateSubscription?.cancel();
    _iceTimeoutTimer?.cancel();
    _remoteRenderer.dispose();
    _peerConnection?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Live Screen View',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textPrimary),
          onPressed: () => Get.back(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.play_circle_outline, color: AppTheme.success),
            tooltip: 'Request Child to Start Stream',
            onPressed: _sendStartStreamCommand,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.textPrimary),
            tooltip: 'Refresh Connection',
            onPressed: _restartConnection,
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Text(
                _status,
                style: const TextStyle(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            ),
            
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black,
                  border: Border.all(color: AppTheme.primaryPurple.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryPurple.withOpacity(0.1),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: RTCVideoView(
                    _remoteRenderer,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}