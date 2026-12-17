import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import 'atualizacao_app.dart';

enum EtapaAtualizacao { nenhuma, baixando, pronta, abrindoInstalador }

/*
Atualização do app Android pelo GitHub. Quando acha uma versão nova, baixa
o APK em segundo plano só se o celular estiver no Wi-Fi. O instalador do
Android só abre quando a pessoa toca em "Atualizar agora". Nos dados
móveis, nada é baixado sem esse toque.
*/
class Atualizador extends ChangeNotifier {
  Atualizador._();
  static final Atualizador instancia = Atualizador._();

  static const _tipoApk = 'application/vnd.android.package-archive';

  /// Versão mais nova que a instalada, quando existe.
  VersaoPublicada? disponivel;
  EtapaAtualizacao etapa = EtapaAtualizacao.nenhuma;
  double? progresso;
  String? erro;
  bool verificando = false;

  String? _arquivo;
  bool _instalarAoTerminar = false;
  DateTime? _ultimaVerificacao;
  AppLifecycleListener? _volta;

  /// O instalador vai abrir sozinho quando o download terminar.
  bool get instalaAoTerminar => _instalarAoTerminar;

  static bool get suportado =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /*
  Consulta o GitHub. Sem [forcar], espera 30 minutos entre uma consulta e
  outra, para não consultar a cada vez que o app volta para a frente.
  */
  Future<VersaoPublicada?> verificar({bool forcar = false}) async {
    final agora = DateTime.now();
    if (!forcar &&
        _ultimaVerificacao != null &&
        agora.difference(_ultimaVerificacao!) < const Duration(minutes: 30)) {
      return disponivel;
    }
    _ultimaVerificacao = agora;
    verificando = true;
    erro = null;
    notifyListeners();
    try {
      final ultima = await buscarUltimaVersao();
      final nova = ultima.maisNovaQueInstalada ? ultima : null;
      // Saiu outra versão ou revisão desde a última consulta: o APK antigo não serve.
      if (nova?.chave != disponivel?.chave &&
          etapa != EtapaAtualizacao.baixando) {
        etapa = EtapaAtualizacao.nenhuma;
        _arquivo = null;
      }
      disponivel = nova;
      // Sem versão nova, o APK que ficou no cache já foi instalado e é apagado.
      if (suportado) unawaited(_limparAntigos());
      if (disponivel != null && suportado) {
        if (await _arquivoCompleto(disponivel!) != null) {
          etapa = EtapaAtualizacao.pronta;
        } else if (etapa == EtapaAtualizacao.nenhuma && await _noWifi()) {
          unawaited(baixar());
        }
      }
      return disponivel;
    } finally {
      verificando = false;
      notifyListeners();
    }
  }

  /// Baixa e, quando terminar, abre o instalador na hora.
  Future<void> atualizarAgora() async {
    if (!suportado || disponivel == null) return;
    erro = null;
    if (etapa == EtapaAtualizacao.pronta) {
      await instalar();
      return;
    }
    _instalarAoTerminar = true;
    notifyListeners();
    if (etapa != EtapaAtualizacao.baixando) await baixar();
  }

  Future<void> baixar() async {
    final versao = disponivel;
    final link = versao?.linkApk;
    if (!suportado || versao == null || link == null) return;
    if (etapa == EtapaAtualizacao.baixando) return;
    etapa = EtapaAtualizacao.baixando;
    progresso = 0;
    erro = null;
    notifyListeners();
    final cliente = http.Client();
    try {
      final destino = await _caminho(versao);
      final parcial = File('$destino.parcial');
      final resposta = await cliente.send(http.Request('GET', Uri.parse(link)));
      if (resposta.statusCode != 200) {
        throw HttpException('código ${resposta.statusCode}');
      }
      final total = resposta.contentLength ?? versao.tamanhoApk;
      var recebido = 0;
      final saida = parcial.openWrite();
      try {
        await for (final pedaco in resposta.stream) {
          saida.add(pedaco);
          recebido += pedaco.length;
          if (total != null && total > 0) {
            final novo = recebido / total;
            if (progresso == null || novo - progresso! >= .01) {
              progresso = novo;
              notifyListeners();
            }
          }
        }
      } finally {
        await saida.close();
      }
      if (total != null && recebido != total) {
        await parcial.delete();
        throw const FormatException('download incompleto');
      }
      await parcial.rename(destino);
      _arquivo = destino;
      etapa = EtapaAtualizacao.pronta;
      progresso = null;
      notifyListeners();
      if (_instalarAoTerminar) await instalar();
    } catch (falha) {
      debugPrint('Falha ao baixar a atualização: $falha');
      etapa = EtapaAtualizacao.nenhuma;
      progresso = null;
      erro =
          'Não foi possível baixar a atualização. Verifique a internet e '
          'tente de novo.';
      _instalarAoTerminar = false;
      notifyListeners();
    } finally {
      cliente.close();
    }
  }

  /// Abre o instalador do Android com o APK já baixado.
  Future<void> instalar() async {
    _instalarAoTerminar = false;
    final versao = disponivel;
    final arquivo = versao == null ? null : await _arquivoCompleto(versao);
    if (arquivo == null) {
      etapa = EtapaAtualizacao.nenhuma;
      notifyListeners();
      return;
    }
    etapa = EtapaAtualizacao.abrindoInstalador;
    notifyListeners();
    /*
    O Android não avisa quando a instalação é cancelada. Se o app volta para
    a frente, a instalação não aconteceu (instalado, o app teria fechado), e
    o APK continua pronto para tentar de novo.
    */
    _volta ??= AppLifecycleListener(
      onResume: () {
        _volta?.dispose();
        _volta = null;
        if (etapa == EtapaAtualizacao.abrindoInstalador) {
          etapa = EtapaAtualizacao.pronta;
          notifyListeners();
        }
      },
    );
    try {
      final resultado = await OpenFilex.open(arquivo, type: _tipoApk);
      if (resultado.type != ResultType.done) {
        throw StateError(resultado.message);
      }
    } catch (falha) {
      debugPrint('Falha ao abrir o instalador: $falha');
      _volta?.dispose();
      _volta = null;
      etapa = EtapaAtualizacao.pronta;
      erro = 'Não foi possível abrir o instalador do Android.';
      notifyListeners();
    }
  }

  Future<bool> _noWifi() async {
    try {
      final redes = await Connectivity().checkConnectivity();
      return redes.contains(ConnectivityResult.wifi) ||
          redes.contains(ConnectivityResult.ethernet);
    } catch (_) {
      return false;
    }
  }

  Future<String> _caminho(VersaoPublicada versao) async {
    final pasta = await getApplicationCacheDirectory();
    return '${pasta.path}/carnalyzer-${versao.chave}.apk';
  }

  /// Caminho do APK da versão, se ele já foi baixado inteiro.
  Future<String?> _arquivoCompleto(VersaoPublicada versao) async {
    try {
      final caminho = _arquivo ?? await _caminho(versao);
      final arquivo = File(caminho);
      if (!await arquivo.exists()) return null;
      final esperado = versao.tamanhoApk;
      if (esperado != null && await arquivo.length() != esperado) return null;
      if (!caminho.endsWith('carnalyzer-${versao.chave}.apk')) return null;
      _arquivo = caminho;
      return caminho;
    } catch (_) {
      return null;
    }
  }

  /// Apaga APKs de versões antigas que ficaram no cache.
  Future<void> _limparAntigos() async {
    try {
      final pasta = await getApplicationCacheDirectory();
      await for (final item in pasta.list()) {
        final nome = item.uri.pathSegments.last;
        final achado = RegExp(
          r'^carnalyzer-(.+)\.apk(\.parcial)?$',
        ).firstMatch(nome);
        if (achado == null) continue;
        final versao = achado.group(1)!;
        if (versao != disponivel?.chave) await item.delete();
      }
    } catch (_) {}
  }
}
