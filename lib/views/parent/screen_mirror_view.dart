import 'package:flutter/material.dart';

import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/services/signaling_service.dart';
import 'package:parental_control_app/utils/logger.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

class ScreenMirrorView extends StatefulWidget {
  final String childId;
  const ScreenMirrorView({super.key, required this.childId});

  @override
  State<ScreenMirrorView> createState() => _ScreenMirrorViewState();
}

class _ScreenMirrorViewState extends State<ScreenMirrorView> {
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  final SignalingService _signalingService = SignalingService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  RTCPeerConnection? _peerConnection;
  String _status = 'Waiting for connection...';

  final Map<String, dynamic> _configuration = {
    'iceServers': [
      {
        'urls': [
          'stun:stun1.l.google.com:19302',
          'stun:stun2.l.google.com:19302',
        ],
      },
    ],
  };

  @override
  void initState() {
    super.initState();
    _initRenderer();
    _startListening();
    _sendStartCommand();
  }

  Future<void> _sendStartCommand() async {
    try {
      Logger.info(
        'Sending startScreenShare command to child',
        tag: 'ScreenMirrorView',
      );
      await _firestore
          .collection('users')
          .doc(widget.childId)
          .collection('commands')
          .add({
            'type': 'startScreenShare',
            'params': {},
            'executed': false,
            'timestamp': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      Logger.error(
        'Error sending start command',
        tag: 'ScreenMirrorView',
        error: e,
      );
    }
  }

  Future<void> _initRenderer() async {
    await _remoteRenderer.initialize();
  }

  Future<void> _startListening() async {
    try {
      setState(() => _status = 'Connecting to child...');

      // 1. Create Peer Connection
      _peerConnection = await createPeerConnection(_configuration);

      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
        Logger.info('Got ICE candidate', tag: 'ScreenMirrorView');
        _signalingService.addCandidate(
          widget.childId,
          candidate.toMap(),
          'calleeCandidates',
        );
      };

      _peerConnection!.onTrack = (RTCTrackEvent event) {
        Logger.info(
          'Got remote track: ${event.streams[0].id}',
          tag: 'ScreenMirrorView',
        );
        if (event.streams.isNotEmpty) {
          _remoteRenderer.srcObject = event.streams[0];
          setState(() {
            _status = 'Connected';
          });
        }
      };

      // 2. Listen for Offer
      _signalingService.getRoomStream(widget.childId).listen((snapshot) async {
        if (snapshot.exists) {
          final data = snapshot.data() as Map<String, dynamic>;

          // Check if we have an offer and haven't answered yet
          if (data['offer'] != null && _peerConnection != null) {
            final remoteDesc = await _peerConnection!.getRemoteDescription();
            if (remoteDesc == null) {
              Logger.info(
                'Got offer, creating answer',
                tag: 'ScreenMirrorView',
              );

              // Set Remote Description
              await _peerConnection!.setRemoteDescription(
                RTCSessionDescription(
                  data['offer']['sdp'],
                  data['offer']['type'],
                ),
              );

              // Create Answer
              final answer = await _peerConnection!.createAnswer();
              await _peerConnection!.setLocalDescription(answer);

              // Send Answer
              await _signalingService.updateRoom(widget.childId, {
                'answer': answer.toMap(),
              });
            }
          }
        }
      });

      // 3. Listen for Remote ICE Candidates
      _signalingService
          .getCandidatesStream(widget.childId, 'callerCandidates')
          .listen((snapshot) {
            for (var change in snapshot.docChanges) {
              if (change.type == DocumentChangeType.added) {
                final data = change.doc.data() as Map<String, dynamic>;
                Logger.info(
                  'Got remote ICE candidate',
                  tag: 'ScreenMirrorView',
                );
                _peerConnection!.addCandidate(
                  RTCIceCandidate(
                    data['candidate'],
                    data['sdpMid'],
                    data['sdpMLineIndex'],
                  ),
                );
              }
            }
          });
    } catch (e) {
      Logger.error('Error in screen mirror', tag: 'ScreenMirrorView', error: e);
      setState(() => _status = 'Error: $e');
    }
  }

  @override
  void dispose() {
    _remoteRenderer.dispose();
    _peerConnection?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live Screen')),
      body: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.primaryPurple.withOpacity(0.3),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: RTCVideoView(
                  _remoteRenderer,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              _status,
              style: AppTheme.darkTheme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
