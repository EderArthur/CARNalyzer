import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'atualizacao_app.dart';

/*
Aviso de versão nova. Ao abrir o app no Android, consulta a última versão
publicada e, se for mais nova que a instalada, mostra uma notificação uma
vez por versão. Tocar na notificação abre a tela Sobre com as novidades.
*/
class AvisoVersao {
  AvisoVersao._();

  static final _notificacoes = FlutterLocalNotificationsPlugin();
  static bool _iniciado = false;

  /// Muda de valor a cada toque na notificação.
  static final ValueNotifier<int> pedidosNovidades = ValueNotifier(0);

  static bool get suportado =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> iniciar() async {
    if (!suportado || _iniciado) return;
    _iniciado = true;
    try {
      await _notificacoes.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (_) => pedidosNovidades.value++,
      );
      // App aberto pela notificação, quando ele estava fechado.
      final abertura = await _notificacoes.getNotificationAppLaunchDetails();
      if (abertura?.didNotificationLaunchApp ?? false) {
        pedidosNovidades.value++;
      }
    } catch (erro) {
      debugPrint('Notificações indisponíveis: $erro');
    }
  }

  static Future<void> verificar({
    required String? jaAvisada,
    required Future<void> Function(String versao) salvarAvisada,
  }) async {
    if (!suportado) return;
    try {
      final ultima = await buscarUltimaVersao();
      if (!ultima.maisNovaQueInstalada || ultima.versao == jaAvisada) return;
      await _notificacoes
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      await _notificacoes.show(
        id: 1,
        title: 'CARNalyzer ${ultima.versao} disponível',
        body: 'Toque para ver as novidades e atualizar.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'atualizacoes',
            'Atualizações',
            channelDescription: 'Aviso de versão nova do CARNalyzer',
          ),
        ),
        payload: 'novidades',
      );
      await salvarAvisada(ultima.versao);
    } catch (erro) {
      debugPrint('Não foi possível verificar a versão nova: $erro');
    }
  }
}
