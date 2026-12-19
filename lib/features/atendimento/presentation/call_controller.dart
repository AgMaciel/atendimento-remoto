import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/signaling_client.dart';
import '../data/webrtc_service.dart';
import '../domain/call_entity.dart';

final callControllerProvider =
    StateNotifierProvider<CallController, CallEntity?>((ref) => CallController());

class CallController extends StateNotifier<CallEntity?> {
  CallController() : super(null);

  static const _backendUrl = String.fromEnvironment(
    'BACKEND_URL',
    defaultValue: 'http://localhost:3000',
  );
  static const _appApiToken = String.fromEnvironment('APP_API_TOKEN');

  final SignalingClient _signaling = SignalingClient(
    _backendUrl,
    authToken: _appApiToken.isNotEmpty ? _appApiToken : null,
  );
  late final WebRtcService webRtcService = WebRtcService(_signaling);

  Map<String, dynamic>? _pendingOffer;
  bool _acceptedBeforeOffer = false;

  /// Chamado quando o push notification de chamada recebida chega
  /// (ver main.dart, handler de push em background/foreground).
  void onIncomingCallPush({required String unitId, required String deviceId}) {
    _pendingOffer = null;
    _acceptedBeforeOffer = false;
    state = CallEntity(unitId: unitId, deviceId: deviceId, status: CallStatus.incoming);

    _signaling.connect(
      unitId: unitId,
      onOffer: (sdp) {
        _pendingOffer = sdp;
        if (_acceptedBeforeOffer) {
          _acceptedBeforeOffer = false;
          _startWebRtcConnection(sdp);
        }
      },
      onAnswer: (_) {}, // não usado no lado do morador (ele responde, não oferta)
      onIceCandidate: (candidate) => webRtcService.addRemoteIceCandidate(candidate),
      onCallCommand: (_) {},
      onPeerLeft: () => endCall(),
    );
  }

  Future<void> acceptCall() async {
    if (state == null) return;
    state = state!.copyWith(status: CallStatus.connecting);

    if (_pendingOffer == null) {
      _acceptedBeforeOffer = true;
      return;
    }

    await _startWebRtcConnection(_pendingOffer!);
  }

  Future<void> _startWebRtcConnection(Map<String, dynamic> offerSdp) async {
    if (state == null) return;
    await webRtcService.init();
    await webRtcService.connectAsAnswerer(state!.unitId, offerSdp);
    state = state!.copyWith(status: CallStatus.active);
  }

  void openDoor() {
    if (state == null) return;
    _signaling.sendCommand(state!.unitId, 'open_door');
  }

  Future<void> endCall() async {
    await webRtcService.hangUp();
    if (state != null) {
      _signaling.sendCommand(state!.unitId, 'hangup');
    }
    state = state?.copyWith(status: CallStatus.ended);
  }

  @override
  void dispose() {
    webRtcService.dispose();
    _signaling.dispose();
    super.dispose();
  }
}
