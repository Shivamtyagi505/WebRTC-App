import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class WebrtcProvider extends ChangeNotifier {
  // Video renderers
  final RTCVideoRenderer localVideoRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteVideoRenderer = RTCVideoRenderer();

  // Media stream and peer connection
  MediaStream? _localStream;
  RTCPeerConnection? _rtcPeerConnection;

  // ICE candidates list
  List<RTCIceCandidate> rtcIceCandidates = [];

  // Media status
  bool _isAudioOn = true;
  bool _isVideoOn = true;
  bool _isFrontCameraSelected = true;

  // Getters
  bool get isAudioOn => _isAudioOn;
  bool get isVideoOn => _isVideoOn;
  bool get isFrontCameraSelected => _isFrontCameraSelected;
  MediaStream? get localStream => _localStream;
  RTCPeerConnection? get rtcPeerConnection => _rtcPeerConnection;

  // Initialize renderers
  Future<void> initializeRenderers() async {
    await localVideoRenderer.initialize();
    await remoteVideoRenderer.initialize();
  }

  // Get user media
  Future<MediaStream> getMedia() async {
    final mediaConstraints = {
      'audio': _isAudioOn,
      'video': _isVideoOn
          ? {'facingMode': _isFrontCameraSelected ? 'user' : 'environment'}
          : false,
    };
    return await navigator.mediaDevices.getUserMedia(mediaConstraints);
  }

  // Setup peer connection
  Future<void> setupPeerConnection({
    required Function(RTCTrackEvent) onTrack,
    Function(RTCIceCandidate)? onIceCandidate,
  }) async {
    // Create peer connection
    _rtcPeerConnection = await createPeerConnection({
      'iceServers': [
        {
          'urls': [
            'stun:stun1.l.google.com:19302',
            'stun:stun2.l.google.com:19302',
          ],
        },
      ],
    });

    // Listen for remote peer media track event
    _rtcPeerConnection!.onTrack = (event) {
      remoteVideoRenderer.srcObject = event.streams[0];
      notifyListeners();
      onTrack(event);
    };

    // Listen for ICE candidates if callback provided
    if (onIceCandidate != null) {
      _rtcPeerConnection!.onIceCandidate = onIceCandidate;
    }

    // Get local stream
    _localStream = await getMedia();

    // Add media tracks to peer connection
    _localStream!.getTracks().forEach((track) {
      _rtcPeerConnection!.addTrack(track, _localStream!);
    });

    // Set source for local video renderer
    localVideoRenderer.srcObject = _localStream;
    notifyListeners();
  }

  // Create and set local offer
  Future<RTCSessionDescription> createOffer() async {
    RTCSessionDescription offer = await _rtcPeerConnection!.createOffer();
    await _rtcPeerConnection!.setLocalDescription(offer);
    return offer;
  }

  // Create and set local answer
  Future<RTCSessionDescription> createAnswer() async {
    RTCSessionDescription answer = await _rtcPeerConnection!.createAnswer();
    await _rtcPeerConnection!.setLocalDescription(answer);
    return answer;
  }

  // Set remote description
  Future<void> setRemoteDescription(RTCSessionDescription description) async {
    await _rtcPeerConnection!.setRemoteDescription(description);
  }

  // Add ICE candidate
  Future<void> addIceCandidate(RTCIceCandidate candidate) async {
    await _rtcPeerConnection!.addCandidate(candidate);
  }

  // Toggle microphone
  void toggleMic() {
    _isAudioOn = !_isAudioOn;
    _localStream?.getAudioTracks().forEach((track) {
      track.enabled = _isAudioOn;
    });
    notifyListeners();
  }

  // Toggle camera
  void toggleCamera() {
    _isVideoOn = !_isVideoOn;
    _localStream?.getVideoTracks().forEach((track) {
      track.enabled = _isVideoOn;
    });
    notifyListeners();
  }

  // Switch camera (front/back)
  void switchCamera() {
    _isFrontCameraSelected = !_isFrontCameraSelected;
    _localStream?.getVideoTracks().forEach((track) {
      // ignore: deprecated_member_use
      track.switchCamera();
    });
    notifyListeners();
  }

  // Dispose resources
  @override
  void dispose() {
    localVideoRenderer.dispose();
    remoteVideoRenderer.dispose();
    _localStream?.dispose();
    _rtcPeerConnection?.dispose();
    super.dispose();
  }
}
