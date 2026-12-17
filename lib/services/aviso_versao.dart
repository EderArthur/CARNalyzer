import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'atualizacao_app.dart';
import 'atualizador.dart';

/*
Resume as notas da versão para a notificação: junta só os títulos em
negrito dos itens (como "**Cabo USB mais robusto:**"), sem as explicações,
que ficam no app. Para na parte de como instalar.
*/
String resumoNovidades(String notas, {int maximo = 4}) {
  final titulos = <String>[];
  for (final linha in notas.split(RegExp(r'\r?\n'))) {
    final texto = linha.trim();
    if (texto.startsWith('#') &&
        texto
            .replaceFirst(RegExp(r'^#+\s*'), '')
            .toLowerCase()
            .startsWith('como instalar')) {
      break;
    }
    final achado = RegExp(r'^[-*]\s+\*\*(.+?)\*\*').firstMatch(texto);
    if (achado == null) continue;
    final titulo = achado.group(1)!.trim().replaceFirst(RegExp(r'[:.]$'), '');
    if (titulo.isNotEmpty && !titulos.contains(titulo)) titulos.add(titulo);
  }
  if (titulos.isEmpty) return '';
  final mostrados = titulos.take(maximo).toList();
  final resto = titulos.length - mostrados.length;
  if (resto > 0) return '${mostrados.join(', ')} e mais $resto';
  if (mostrados.length == 1) return mostrados.first;
  return '${mostrados.sublist(0, mostrados.length - 1).join(', ')} e '
      '${mostrados.last}';
}

/*
Aviso de versão nova. Ao abrir o app no Android (e ao voltar para ele),
consulta a última versão publicada e, se for mais nova que a instalada,
mostra uma notificação uma vez por versão. Tocar na notificação abre a tela
Sobre com as novidades.
*/
class AvisoVersao {
  AvisoVersao._();

  static final _notificacoes = FlutterLocalNotificationsPlugin();
  static bool _iniciado = false;

  /// Preferência com a última publicação já avisada (versão+build).
  static const chaveAvisada = 'carnalyzer.versao.avisada';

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
      // Também começa o download no Wi-Fi, sem abrir o instalador.
      final ultima = await Atualizador.instancia.verificar();
      if (ultima == null || ultima.chave == jaAvisada) return;
      await _notificacoes
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      if (await mostrar(ultima)) await salvarAvisada(ultima.chave);
    } catch (erro) {
      debugPrint('Não foi possível verificar a versão nova: $erro');
    }
  }

  /*
  Mostra a notificação de versão nova. Também é usada pela verificação em
  segundo plano, com o app fechado, por isso inicia o plugin se precisar.
  */
  static Future<bool> mostrar(VersaoPublicada versao) async {
    try {
      if (!_iniciado) {
        await _notificacoes.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          ),
        );
      }
      final resumo = resumoNovidades(versao.notas);
      final texto = resumo.isEmpty
          ? 'Toque para ver as novidades e atualizar.'
          : 'Novidades: $resumo.';
      await _notificacoes.show(
        id: 1,
        title: 'CARNalyzer ${versao.rotulo} disponível',
        body: texto,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'atualizacoes',
            'Atualizações',
            channelDescription: 'Aviso de versão nova do CARNalyzer',
            styleInformation: BigTextStyleInformation(texto),
          ),
        ),
        payload: 'novidades',
      );
      return true;
    } catch (erro) {
      debugPrint('Não foi possível mostrar o aviso de versão nova: $erro');
      return false;
    }
  }
}
