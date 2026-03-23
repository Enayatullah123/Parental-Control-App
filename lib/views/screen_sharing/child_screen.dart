import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:screen_share_plugin/screen_share_plugin.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/widgets/modern_button.dart';

class ChildScreenShare extends StatefulWidget {
  const ChildScreenShare({super.key});

  @override
  _ChildScreenShareState createState() => _ChildScreenShareState();
}

class _ChildScreenShareState extends State<ChildScreenShare> {
  static const platform = MethodChannel('com.example.parental_control_app/foreground_service');
  static const int MAX_RECONNECTION_ATTEMPTS = 5;
  static const Duration RECONNECTION_DELAY = Duration(seconds: 5);
  static const Duration ICE_TIMEOUT = Duration(seconds: 20);

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final db = FirebaseDatabase.instance.ref('screen_share').child(FirebaseAuth.instance.currentUser?.uid ?? "");
  
  bool _isSharing = false;
  bool _isReconnecting = false;
  String _status = "Idle";
  int _reconnectionAttempts = 0;
  Timer? _reconnectionTimer;
  Timer? _iceTimeoutTimer;

  MediaStream? _localStream;
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  RTCPeerConnection? _peerConnection;
  StreamSubscription? _answerSubscription;
  StreamSubscription? _iceCandidateSubscription;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      await _localRenderer.initialize();
      await _setupFCM();
      await _checkNetwork();
    } catch (e) {
      print("Error initializing services: $e");
      setState(() => _status = "Init error: $e");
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

  Future<void> _setupFCM() async {
    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      
      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        String? token = await _fcm.getToken();
        if (token != null) {
          await db.child('fcm_token').set(token);
          print("FCM Token set: $token");
        }

        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          print('Foreground message received: ${message.data}');
          if (message.data['command'] == 'start_stream') {
            if (!_isSharing) _startScreenSharing();
          } else if (message.data['command'] == 'stop_stream') {
            if (_isSharing) _stopScreenSharing();
          }
        });

        FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
          if (message != null && message.data['command'] == 'start_stream') {
            if (!_isSharing) _startScreenSharing();
          }
        });
      } else {
        setState(() => _status = "Notifications not authorized");
      }
    } catch (e) {
      print("FCM setup error: $e");
      setState(() => _status = "FCM error: $e");
    }
  }

  void _handleConnectionStateChange(RTCPeerConnectionState state) {
    print("Connection State Changed: $state");
    
    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        setState(() {
          _status = "Connected";
          _isReconnecting = false;
          _reconnectionAttempts = 0;
        });
        _reconnectionTimer?.cancel();
        _iceTimeoutTimer?.cancel();
        break;
        
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        setState(() => _status = "Connection failed or disconnected: $state");
        if (!_isReconnecting && _reconnectionAttempts < MAX_RECONNECTION_ATTEMPTS) {
          _handleReconnection();
        }
        break;
        
      default:
        setState(() => _status = "Connection: $state");
    }
  }

  void _handleReconnection() {
    setState(() {
      _isReconnecting = true;
      _reconnectionAttempts++;
      _status = "Reconnecting (Attempt $_reconnectionAttempts)...";
    });

    _reconnectionTimer?.cancel();
    _reconnectionTimer = Timer(RECONNECTION_DELAY, () async {
      await _restartConnection();
    });
  }

  Future<void> _restartConnection() async {
    try {
      await _stopScreenSharing();
      await Future.delayed(const Duration(seconds: 1));
      await _startScreenSharing();
    } catch (e) {
      print("Reconnection failed: $e");
      setState(() => _status = "Reconnection failed: $e");
    }
  }

  Future<void> _startScreenSharing() async {
    try {
      setState(() => _status = "Starting screen share...");

      await _checkNetwork();
      await _stopScreenSharing(); // Ensure clean state
      try {
        await ScreenSharePlugin.startScreenShare();
      } catch (e) {
        print("Screen share permission error: $e");
        setState(() => _status = "Screen share permission denied: $e");
        return;
      }
      await _startForegroundService();

      _localStream = await navigator.mediaDevices.getDisplayMedia({
        'video': true,
        'audio': false,
      });

      _localRenderer.srcObject = _localStream;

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

      _peerConnection!.onConnectionState = _handleConnectionStateChange;
      
      _peerConnection!.onIceConnectionState = (RTCIceConnectionState state) {
        print("ICE Connection State: $state");
        setState(() => _status = "ICE: $state");
        if (state == RTCIceConnectionState.RTCIceConnectionStateFailed ||
            state == RTCIceConnectionState.RTCIceConnectionStateDisconnected) {
          if (!_isReconnecting && _reconnectionAttempts < MAX_RECONNECTION_ATTEMPTS) {
            _handleReconnection();
          }
        }
      };

      _peerConnection!.onIceGatheringState = (state) {
        print("ICE Gathering State: $state");
      };

      _peerConnection!.onSignalingState = (state) {
        print("Signaling State: $state");
      };

      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) async {
        try {
          print("ICE Candidate: ${candidate.candidate}, sdpMid: ${candidate.sdpMid}, sdpMLineIndex: ${candidate.sdpMLineIndex}");
          await db.child('ice_child').push().set({
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
          });
        } catch (e) {
          print("Error sending ICE candidate: $e");
        }
      };

      _localStream!.getTracks().forEach((track) {
        print("Adding track: ${track.kind}");
        _peerConnection!.addTrack(track, _localStream!);
      });

      RTCSessionDescription offer = await _peerConnection!.createOffer({
        'offerToReceiveAudio': false,
        'offerToReceiveVideo': false,
      });

      await _peerConnection!.setLocalDescription(offer);
      
      await db.child('offer').set({
        'type': offer.type,
        'sdp': offer.sdp,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      _setupAnswerListener();
      _setupIceCandidateListener();

      // Start ICE timeout timer
      _iceTimeoutTimer?.cancel();
      _iceTimeoutTimer = Timer(ICE_TIMEOUT, () {
        if (_peerConnection!.iceConnectionState != RTCIceConnectionState.RTCIceConnectionStateConnected &&
            !_isReconnecting) {
          print("ICE negotiation timed out");
          _handleReconnection();
        }
      });

      setState(() {
        _isSharing = true;
        _status = "Screen sharing active";
      });
    } catch (e) {
      print("Screen sharing error: $e");
      setState(() => _status = "Error: $e");
      await _stopScreenSharing();
    }
  }

  void _setupAnswerListener() {
    _answerSubscription?.cancel();
    _answerSubscription = db.child('answer').onValue.listen((event) async {
      if (event.snapshot.value != null && _peerConnection != null) {
        try {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          print("Received answer: $data");

          if (!data.containsKey('sdp') || !data.containsKey('type')) {
            print("Invalid answer format");
            return;
          }

          if (_peerConnection!.signalingState == RTCSignalingState.RTCSignalingStateHaveLocalOffer) {
            final answer = RTCSessionDescription(
              data['sdp'] as String,
              data['type'] as String,
            );
            await _peerConnection!.setRemoteDescription(answer);
            print("Remote description set successfully");
          } else {
            print("Invalid signaling state: ${_peerConnection!.signalingState}");
          }
        } catch (e) {
          print("Error processing answer: $e");
          setState(() => _status = "Answer error: $e");
        }
      }
    });
  }

  void _setupIceCandidateListener() {
    _iceCandidateSubscription?.cancel();
    _iceCandidateSubscription = db.child('ice_parent').onChildAdded.listen((event) async {
      if (event.snapshot.value != null && _peerConnection != null) {
        try {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          print("Processing ICE candidate: $data");

          if (!data.containsKey('candidate') || 
              !data.containsKey('sdpMid') || 
              !data.containsKey('sdpMLineIndex')) {
            print("Invalid ICE candidate format");
            return;
          }

          await _peerConnection!.addCandidate(RTCIceCandidate(
            data['candidate'] as String,
            data['sdpMid'] as String,
            data['sdpMLineIndex'] as int,
          ));
          print("ICE candidate added successfully");
        } catch (e) {
          print("Error adding ICE candidate: $e");
        }
      }
    });
  }

  Future<void> _stopScreenSharing() async {
    try {
      _reconnectionTimer?.cancel();
      _iceTimeoutTimer?.cancel();
      _answerSubscription?.cancel();
      _iceCandidateSubscription?.cancel();
      
      await ScreenSharePlugin.stopScreenShare();
      await _stopForegroundService();

      _localStream?.getTracks().forEach((track) => track.stop());
      _localStream?.dispose();
      _localRenderer.srcObject = null;
      
      await _peerConnection?.close();
      _peerConnection = null;

      await Future.wait([
        db.child('offer').remove(),
        db.child('answer').remove(),
        db.child('ice_child').remove(),
        db.child('ice_parent').remove(),
      ]);

      setState(() {
        _isSharing = false;
        _isReconnecting = false;
        _status = "Screen sharing stopped";
      });
    } catch (e) {
      print("Error stopping screen share: $e");
      setState(() => _status = "Stop error: $e");
    }
  }

  Future<void> _startForegroundService() async {
    try {
      await platform.invokeMethod('startService');
      print('Foreground service started');
    } catch (e) {
      print('Failed to start foreground service: $e');
      rethrow;
    }
  }

  Future<void> _stopForegroundService() async {
    try {
      await platform.invokeMethod('stopService');
      print('Foreground service stopped');
    } catch (e) {
      print('Failed to stop foreground service: $e');
    }
  }

  @override
  void dispose() {
    _reconnectionTimer?.cancel();
    _iceTimeoutTimer?.cancel();
    _answerSubscription?.cancel();
    _iceCandidateSubscription?.cancel();
    _localRenderer.dispose();
    _localStream?.dispose();
    _peerConnection?.close();
    _stopForegroundService();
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
          'Screen Sharing',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _isSharing ? Icons.stop_circle_outlined : Icons.play_circle_outline,
              color: _isSharing ? AppTheme.error : AppTheme.success,
            ),
            onPressed: _isSharing ? _stopScreenSharing : _startScreenSharing,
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
            
            if (_isSharing)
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
                      _localRenderer,
                      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
                    ),
                  ),
                ),
              )
            else
              Column(
                children: [
                  Icon(
                    Icons.screen_share_outlined,
                    size: 80,
                    color: AppTheme.textSecondary.withOpacity(0.3),
                  ),
                  const SizedBox(height: 24),
                  ModernButton(
                    label: 'Start Sharing',
                    icon: Icons.play_arrow_rounded,
                    onPressed: _startScreenSharing,
                    width: 200,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}