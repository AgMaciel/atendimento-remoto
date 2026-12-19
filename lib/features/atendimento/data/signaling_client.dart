import 'package:socket_io_client/socket_io_client.dart' as io;

/// Cliente fino sobre Socket.io, responsável apenas por transportar as
/// mensagens de sinalização WebRTC (offer/answer/ICE) até o backend.
/// A lógica de mídia em si vive em [WebRtcService].
class SignalingClient {
  SignalingClient(this.backendUrl, {this.authToken});

  final String backendUrl;
  final String? authToken;
  io.Socket? _socket;

  void connect({
    required String unitId,
    required void Function(Map<String, dynamic> sdp) onOffer,
    required void Function(Map<String, dynamic> sdp) onAnswer,
    required void Function(Map<String, dynamic> candidate) onIceCandidate,
    required void Function(String command) onCallCommand,
    required void Function() onPeerLeft,
  }) {
    final builder = io.OptionBuilder()
        .setTransports(['websocket'])
        .disableAutoConnect();

    if (authToken != null && authToken!.isNotEmpty) {
      builder.setAuth({'token': authToken});
    }

    _socket = io.io(backendUrl, builder.build());

    _socket!
      ..onConnect((_) => _socket!.emit('join_call', {'unitId': unitId, 'role': 'resident'}))
      ..on('webrtc_offer', (data) => onOffer(Map<String, dynamic>.from(data['sdp'])))
      ..on('webrtc_answer', (data) => onAnswer(Map<String, dynamic>.from(data['sdp'])))
      ..on('ice_candidate', (data) => onIceCandidate(Map<String, dynamic>.from(data['candidate'])))
      ..on('call_command', (data) => onCallCommand(data['command'] as String))
      ..on('peer_left', (_) => onPeerLeft())
      ..connect();
  }

  void sendAnswer(String unitId, Map<String, dynamic> sdp) {
    _socket?.emit('webrtc_answer', {'unitId': unitId, 'sdp': sdp});
  }

  void sendIceCandidate(String unitId, Map<String, dynamic> candidate) {
    _socket?.emit('ice_candidate', {'unitId': unitId, 'candidate': candidate});
  }

  void sendCommand(String unitId, String command) {
    _socket?.emit('call_command', {'unitId': unitId, 'command': command});
  }

  void dispose() {
    _socket?.dispose();
  }
}
