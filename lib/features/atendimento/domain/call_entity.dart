enum CallStatus { incoming, connecting, active, ended }

class CallEntity {
  const CallEntity({
    required this.unitId,
    required this.deviceId,
    required this.status,
    this.mediaHint = 'webrtc',
  });

  final String unitId;
  final String deviceId;
  final CallStatus status;
  final String mediaHint;

  CallEntity copyWith({CallStatus? status}) {
    return CallEntity(
      unitId: unitId,
      deviceId: deviceId,
      status: status ?? this.status,
      mediaHint: mediaHint,
    );
  }
}
