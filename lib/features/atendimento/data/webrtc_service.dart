import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'signaling_client.dart';

/// Encapsula toda a lógica de WebRTC (flutter_webrtc). A tela de chamada
/// só interage com renderers e chama connectAsAnswerer/hangUp — não
/// precisa conhecer detalhes de SDP/ICE.
class WebRtcService {
  WebRtcService(this._signaling);

  final SignalingClient _signaling;
  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  static const _turnUrl = String.fromEnvironment('TURN_URL');
  static const _turnUsername = String.fromEnvironment('TURN_USERNAME');
  static const _turnCredential = String.fromEnvironment('TURN_CREDENTIAL');

  static Map<String, dynamic> get _iceServers {
    final servers = <Map<String, dynamic>>[
      {'urls': 'stun:stun.l.google.com:19302'},
    ];
    if (_turnUrl.isNotEmpty) {
      servers.add({
        'urls': _turnUrl,
        if (_turnUsername.isNotEmpty) 'username': _turnUsername,
        if (_turnCredential.isNotEmpty) 'credential': _turnCredential,
      });
    }
    return {'iceServers': servers};
  }

  Future<void> init() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();
  }

  Future<void> connectAsAnswerer(String unitId, Map<String, dynamic> offerSdp) async {
    _peerConnection = await createPeerConnection(_iceServers);

    _localStream = await navigator.mediaDevices.getUserMedia({'audio': true, 'video': true});
    localRenderer.srcObject = _localStream;
    for (final track in _localStream!.getTracks()) {
      await _peerConnection!.addTrack(track, _localStream!);
    }

    _peerConnection!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        remoteRenderer.srcObject = event.streams.first;
      }
    };

    _peerConnection!.onIceCandidate = (candidate) {
      _signaling.sendIceCandidate(unitId, candidate.toMap());
    };

    await _peerConnection!.setRemoteDescription(
      RTCSessionDescription(offerSdp['sdp'], offerSdp['type']),
    );

    final answer = await _peerConnection!.createAnswer();
    await _peerConnection!.setLocalDescription(answer);
    _signaling.sendAnswer(unitId, answer.toMap());
  }

  Future<void> addRemoteIceCandidate(Map<String, dynamic> candidateMap) async {
    await _peerConnection?.addCandidate(RTCIceCandidate(
      candidateMap['candidate'],
      candidateMap['sdpMid'],
      candidateMap['sdpMLineIndex'],
    ));
  }

  Future<void> hangUp() async {
    await _localStream?.dispose();
    await _peerConnection?.close();
    _peerConnection = null;
  }

  void dispose() {
    hangUp(); // fire-and-forget: fecha tracks e peer-connection
    localRenderer.dispose();
    remoteRenderer.dispose();
  }
}
