import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart' hide navigator;
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:parental_control_app/services/signaling_service.dart';
import 'package:parental_control_app/utils/logger.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ScreenShareService extends GetxService {
  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  final SignalingService _signalingService = SignalingService();
  final RxBool isSharing = false.obs;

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

  Future<void> startScreenShare() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      Logger.info('Starting screen share setup...', tag: 'ScreenShareService');

      // 1. Create Peer Connection
      _peerConnection = await createPeerConnection(_configuration);

      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
        Logger.info(
          'Got ICE candidate: ${candidate.candidate}',
          tag: 'ScreenShareService',
        );
        _signalingService.addCandidate(
          user.uid,
          candidate.toMap(),
          'callerCandidates',
        );
      };

      _peerConnection!.onConnectionState = (RTCPeerConnectionState state) {
        Logger.info(
          'Connection state change: $state',
          tag: 'ScreenShareService',
        );
      };

      // 2. Get User Media (Screen)
      final Map<String, dynamic> mediaConstraints = {
        'audio': false,
        'video': {
          'mandatory': {
            'minWidth': '1280',
            'minHeight': '720',
            'minFrameRate': '30',
          },
          'optional': [],
        },
      };

      _localStream = await navigator.mediaDevices.getDisplayMedia(
        mediaConstraints,
      );

      _localStream!.getTracks().forEach((track) {
        _peerConnection!.addTrack(track, _localStream!);
      });

      // 3. Create Room in Firestore
      await _signalingService.createRoom(user.uid);

      // 4. Create Offer
      RTCSessionDescription offer = await _peerConnection!.createOffer();
      await _peerConnection!.setLocalDescription(offer);

      Logger.info('Created offer', tag: 'ScreenShareService');

      // 5. Send Offer to Firestore
      await _signalingService.updateRoom(user.uid, {'offer': offer.toMap()});

      isSharing.value = true;

      // 6. Listen for Answer
      _signalingService.getRoomStream(user.uid).listen((snapshot) async {
        if (snapshot.exists) {
          final data = snapshot.data() as Map<String, dynamic>;
          if (data['answer'] != null && _peerConnection != null) {
            final remoteDesc = _peerConnection!.getRemoteDescription();
            if (await remoteDesc == null) {
              Logger.info(
                'Got answer, setting remote description',
                tag: 'ScreenShareService',
              );
              var answer = RTCSessionDescription(
                data['answer']['sdp'],
                data['answer']['type'],
              );
              await _peerConnection!.setRemoteDescription(answer);
            }
          }
        }
      });

      // 7. Listen for Remote ICE Candidates
      _signalingService
          .getCandidatesStream(user.uid, 'calleeCandidates')
          .listen((snapshot) {
            for (var change in snapshot.docChanges) {
              if (change.type == DocumentChangeType.added) {
                final data = change.doc.data() as Map<String, dynamic>;
                Logger.info(
                  'Got remote ICE candidate',
                  tag: 'ScreenShareService',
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
      Logger.error(
        'Error starting screen share',
        tag: 'ScreenShareService',
        error: e,
      );
      await stopScreenShare();
    }
  }

  Future<void> stopScreenShare() async {
    try {
      await _localStream?.dispose();
      await _peerConnection?.close();
      _peerConnection = null;
      _localStream = null;
      isSharing.value = false;
      Logger.info('Stopped screen share', tag: 'ScreenShareService');
    } catch (e) {
      Logger.error(
        'Error stopping screen share',
        tag: 'ScreenShareService',
        error: e,
      );
    }
  }
}
