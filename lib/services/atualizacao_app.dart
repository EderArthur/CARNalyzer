import 'dart:convert';

import 'package:http/http.dart' as http;

/// Versão deste build. Mantenha igual ao `version` do pubspec.yaml.
const versaoApp = '1.1.1';

const repositorioApp = 'EderArthur/CARNalyzer';

/// Página com a versão mais recente publicada (APK).
const linkDownloadApp = 'https://github.com/$repositorioApp/releases/latest';

/// Versão web publicada pelo GitHub Pages.
const linkVersaoWeb = 'https://ederarthur.github.io/CARNalyzer/';

/// Ative quando a versão web estiver publicada.
const versaoWebPublicada = true;

/*
Página que já começa a baixar o APK e mostra os detalhes da última versão.
Vai junto com a versão web, então só vale quando ela estiver publicada.
*/
const linkPaginaDownload = '${linkVersaoWeb}baixar/';

/// Endereço do QR code de download.
const linkQrDownload = versaoWebPublicada
    ? linkPaginaDownload
    : linkDownloadApp;

class VersaoPublicada {
  final String versao;
  final String linkPagina;
  final String? linkApk;

  /// Texto das notas da versão no GitHub, em markdown.
  final String notas;

  /// Tamanho do APK em bytes, para conferir o download.
  final int? tamanhoApk;

  const VersaoPublicada({
    required this.versao,
    required this.linkPagina,
    this.linkApk,
    this.notas = '',
    this.tamanhoApk,
  });

  bool get maisNovaQueInstalada => compararVersoes(versao, versaoApp) > 0;
}

/// Compara "1.2.0" com "1.10.0" número a número. Ignora prefixo "v".
int compararVersoes(String a, String b) {
  List<int> partes(String v) => v
      .trim()
      .replaceFirst(RegExp(r'^[vV]'), '')
      .split(RegExp(r'[.+-]'))
      .map((p) => int.tryParse(p) ?? 0)
      .toList();
  final pa = partes(a);
  final pb = partes(b);
  for (var i = 0; i < 3; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// Consulta a última versão publicada nas Releases do GitHub.
/// Com [versao], consulta essa versão específica em vez da última.
Future<VersaoPublicada> buscarUltimaVersao({
  http.Client? client,
  String? versao,
}) async {
  final c = client ?? http.Client();
  final caminho = versao == null ? 'latest' : 'tags/v$versao';
  try {
    final response = await c
        .get(
          Uri.parse(
            'https://api.github.com/repos/$repositorioApp/releases/$caminho',
          ),
          headers: {'Accept': 'application/vnd.github+json'},
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 404) {
      throw const FormatException('Nenhuma versão foi publicada ainda.');
    }
    if (response.statusCode != 200) {
      throw FormatException(
        'O GitHub não respondeu como esperado (código ${response.statusCode}).',
      );
    }
    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic> || json['tag_name'] is! String) {
      throw const FormatException('Resposta inválida do GitHub.');
    }
    String? apk;
    int? tamanho;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is Map &&
            '${asset['name']}'.toLowerCase().endsWith('.apk') &&
            asset['browser_download_url'] is String) {
          apk = asset['browser_download_url'] as String;
          tamanho = asset['size'] is int ? asset['size'] as int : null;
          break;
        }
      }
    }
    return VersaoPublicada(
      versao: (json['tag_name'] as String).replaceFirst(RegExp(r'^[vV]'), ''),
      linkPagina: json['html_url'] is String
          ? json['html_url'] as String
          : linkDownloadApp,
      linkApk: apk,
      notas: json['body'] is String ? json['body'] as String : '',
      tamanhoApk: tamanho,
    );
  } finally {
    if (client == null) c.close();
  }
}
