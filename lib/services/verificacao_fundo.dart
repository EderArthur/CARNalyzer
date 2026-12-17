import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'atualizacao_app.dart';
import 'aviso_versao.dart';

/*
Procura versão nova mesmo com o app fechado. O Android roda a tarefa mais ou
menos a cada 6 horas, quando há internet. O horário não é exato: o Android
junta as tarefas para poupar bateria, e algumas marcas atrasam ou cancelam
tarefas de apps pouco usados.
*/
class VerificacaoFundo {
  VerificacaoFundo._();

  static const _nomeUnico = 'carnalyzer-verificar-atualizacao';
  static const _tarefa = 'verificarAtualizacao';
  static const intervalo = Duration(hours: 6);
  static bool _agendada = false;

  static bool get suportado =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> agendar() async {
    if (!suportado || _agendada) return;
    _agendada = true;
    try {
      await Workmanager().initialize(tarefaEmSegundoPlano);
      await Workmanager().registerPeriodicTask(
        _nomeUnico,
        _tarefa,
        frequency: intervalo,
        initialDelay: const Duration(minutes: 30),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (erro) {
      debugPrint(
        'Não foi possível agendar a verificação em segundo plano: $erro',
      );
    }
  }
}

/// Executada pelo Android em segundo plano, fora da tela do app.
@pragma('vm:entry-point')
void tarefaEmSegundoPlano() {
  Workmanager().executeTask((tarefa, dados) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      final ultima = await buscarUltimaVersao();
      if (!ultima.maisNovaQueInstalada) return true;
      final preferencias = await SharedPreferences.getInstance();
      await preferencias.reload();
      if (preferencias.getString(AvisoVersao.chaveAvisada) == ultima.chave) {
        return true;
      }
      if (await AvisoVersao.mostrar(ultima)) {
        await preferencias.setString(AvisoVersao.chaveAvisada, ultima.chave);
      }
    } catch (erro) {
      // Sem internet ou GitHub fora do ar: tenta de novo na próxima rodada.
      debugPrint('Verificação em segundo plano falhou: $erro');
    }
    return true;
  });
}
