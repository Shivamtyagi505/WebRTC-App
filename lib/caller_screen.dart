import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:provider/provider.dart';
import 'package:webrtc_demo_app/provider/webrtc_provider.dart';
import 'package:webrtc_demo_app/service/signaling_service.dart';

class CallScreen extends StatefulWidget {
  final String callerId, calleeId;
  final dynamic offer;
  const CallScreen({
    super.key,
    this.offer,
    required this.callerId,
    required this.calleeId,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  // socket instance
  final socket = SignallingService.instance.socket;

  @override
  void initState() {
    super.initState();
    // Setup peer connection using provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setupPeerConnection();
    });
  }

  @override
  void setState(fn) {
    if (mounted) {
      super.setState(fn);
    }
  }

  Future<void> _setupPeerConnection() async {
    final provider = Provider.of<WebrtcProvider>(context, listen: false);

    // Initialize renderers
    await provider.initializeRenderers();

    // Setup peer connection
    if (widget.offer != null) {
      // For incoming call
      await provider.setupPeerConnection(
        onTrack: (event) {
          setState(() {});
        },
      );

      // Listen for Remote IceCandidate
      socket!.on("IceCandidate", (data) {
        String candidate = data["iceCandidate"]["candidate"];
        String sdpMid = data["iceCandidate"]["id"];
        int sdpMLineIndex = data["iceCandidate"]["label"];

        // Add iceCandidate
        provider.addIceCandidate(
          RTCIceCandidate(candidate, sdpMid, sdpMLineIndex),
        );
      });

      // Set SDP offer as remoteDescription
      await provider.setRemoteDescription(
        RTCSessionDescription(widget.offer["sdp"], widget.offer["type"]),
      );

      // Create SDP answer
      RTCSessionDescription answer = await provider.createAnswer();

      // Send SDP answer to remote peer over signalling
      socket!.emit("answerCall", {
        "callerId": widget.callerId,
        "sdpAnswer": answer.toMap(),
      });
    } else {
      // For outgoing call
      await provider.setupPeerConnection(
        onTrack: (event) {
          setState(() {});
        },
        onIceCandidate: (RTCIceCandidate candidate) {
          provider.rtcIceCandidates.add(candidate);
        },
      );

      // When call is accepted by remote peer
      socket!.on("callAnswered", (data) async {
        // Set SDP answer as remoteDescription
        await provider.setRemoteDescription(
          RTCSessionDescription(
            data["sdpAnswer"]["sdp"],
            data["sdpAnswer"]["type"],
          ),
        );

        // Send iceCandidate generated to remote peer over signalling
        for (RTCIceCandidate candidate in provider.rtcIceCandidates) {
          socket!.emit("IceCandidate", {
            "calleeId": widget.calleeId,
            "iceCandidate": {
              "id": candidate.sdpMid,
              "label": candidate.sdpMLineIndex,
              "candidate": candidate.candidate,
            },
          });
        }
      });

      // Create SDP Offer
      RTCSessionDescription offer = await provider.createOffer();

      // Make a call to remote peer over signalling
      socket!.emit('makeCall', {
        "calleeId": widget.calleeId,
        "sdpOffer": offer.toMap(),
      });
    }
  }

  void _leaveCall() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<WebrtcProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.background,
          appBar: AppBar(title: const Text("P2P Call App")),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      RTCVideoView(
                        provider.remoteVideoRenderer,
                        objectFit:
                            RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                      ),
                      Positioned(
                        right: 20,
                        bottom: 20,
                        child: SizedBox(
                          height: 150,
                          width: 120,
                          child: RTCVideoView(
                            provider.localVideoRenderer,
                            mirror: provider.isFrontCameraSelected,
                            objectFit: RTCVideoViewObjectFit
                                .RTCVideoViewObjectFitCover,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      IconButton(
                        icon: Icon(
                          provider.isAudioOn ? Icons.mic : Icons.mic_off,
                        ),
                        onPressed: provider.toggleMic,
                      ),
                      IconButton(
                        icon: const Icon(Icons.call_end),
                        iconSize: 30,
                        onPressed: _leaveCall,
                      ),
                      IconButton(
                        icon: const Icon(Icons.cameraswitch),
                        onPressed: provider.switchCamera,
                      ),
                      IconButton(
                        icon: Icon(
                          provider.isVideoOn
                              ? Icons.videocam
                              : Icons.videocam_off,
                        ),
                        onPressed: provider.toggleCamera,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    // Provider will handle disposal
    super.dispose();
  }
}
