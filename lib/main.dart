import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'core/theme/app_theme.dart';
import 'features/atendimento/presentation/call_controller.dart';
import 'features/atendimento/presentation/pages/incoming_call_page.dart';

/// Handler de push em background (app fechado/minimizado).
/// Precisa ser uma top-level function.
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  final data = message.data;
  if (data['type'] != 'incoming_call') return;

  final unitId = data['unitId'] as String? ?? '';
  final deviceId = data['deviceId'] as String? ?? '';

  await FlutterCallkitIncoming.showCallkitIncoming(
    CallKitParams(
      id: unitId.isNotEmpty ? unitId : DateTime.now().millisecondsSinceEpoch.toString(),
      nameCaller: 'Portaria - Unidade $unitId',
      appName: 'Atendimento Remoto',
      type: 1, // 1 = vídeo
      duration: 30000,
      textAccept: 'Atender',
      textDecline: 'Recusar',
      extra: <String, dynamic>{'unitId': unitId, 'deviceId': deviceId},
      android: const AndroidParams(
        isCustomNotification: true,
        isShowLogo: false,
        ringtonePath: 'system_ringtone_default',
      ),
      ios: const IOSParams(
        handleType: 'generic',
        supportsVideo: true,
      ),
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase não configurado: $e');
  }

  runApp(const ProviderScope(child: AtendimentoApp()));
}

class AtendimentoApp extends ConsumerStatefulWidget {
  const AtendimentoApp({super.key});

  @override
  ConsumerState<AtendimentoApp> createState() => _AtendimentoAppState();
}

class _AtendimentoAppState extends ConsumerState<AtendimentoApp> {
  @override
  void initState() {
    super.initState();
    try {
      // Push recebido com app em primeiro plano
      FirebaseMessaging.onMessage.listen((message) {
        final data = message.data;
        if (data['type'] == 'incoming_call') {
          ref.read(callControllerProvider.notifier).onIncomingCallPush(
                unitId: data['unitId'] as String,
                deviceId: data['deviceId'] as String,
              );
        }
      });
    } catch (e) {
      debugPrint('FirebaseMessaging indisponível: $e');
    }

    try {
      // Eventos da tela nativa de chamada (CallKit / Android)
      FlutterCallkitIncoming.onEvent.listen((event) {
        if (event == null) return;
        final extra = Map<String, dynamic>.from(event.body['extra'] ?? {});
        final unitId = extra['unitId'] as String? ?? '';
        final deviceId = extra['deviceId'] as String? ?? '';

        if (event.event == Event.actionCallAccept && unitId.isNotEmpty) {
          final controller = ref.read(callControllerProvider.notifier);
          controller.onIncomingCallPush(unitId: unitId, deviceId: deviceId);
          controller.acceptCall();
        } else if (event.event == Event.actionCallDecline ||
            event.event == Event.actionCallEnded) {
          ref.read(callControllerProvider.notifier).endCall();
        }
      });
    } catch (e) {
      debugPrint('CallKit indisponível nesta plataforma: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Atendimento remoto',
      theme: appTheme,
      home: const IncomingCallPage(),
    );
  }
}
