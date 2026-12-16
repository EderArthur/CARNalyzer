import 'dart:convert';

import 'package:http/http.dart' as http;

/// Versão deste build. Mantenha igual ao `version` do pubspec.yaml.
const versaoApp = '1.2.2';

/// Número depois do + no `version` do pubspec.yaml.
const buildApp = 16;

/*
Quantas vezes esta versão já foi publicada. Fica em 1 numa versão nova e
sobe quando uma correção é publicada por cima da mesma versão.
*/
const revisaoApp = 2;

/// Texto da versão para mostrar na tela, como "1.2.2 (revisão 2)".
String rotuloVersao(String versao, int? revisao) {
  if (revisao == null || revisao <= 1) return versao;
  return '$versao (revisão $revisao)';
}

/*
Identifica o build instalado. Muda quando sai uma revisão da mesma versão,
então as novidades aparecem de novo depois de atualizar.
*/
String get chaveVersaoApp => '$versaoApp+$buildApp';

/// Versão instalada, pronta para mostrar.
String get rotuloVersaoApp => rotuloVersao(versaoApp, revisaoApp);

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

  /// Build do APK publicado. Nulo nas versões publicadas antes da 1.2.2.
  final int? build;

  /// Revisão da versão publicada, quando o rótulo do APK informa.
  final int? revisao;

  final String linkPagina;
  final String? linkApk;

  /// Texto das notas da versão no GitHub, em markdown.
  final String notas;

  /// Tamanho do APK em bytes, para conferir o download.
  final int? tamanhoApk;

  const VersaoPublicada({
    required this.versao,
    this.build,
    this.revisao,
    required this.linkPagina,
    this.linkApk,
    this.notas = '',
    this.tamanhoApk,
  });

  /*
  Compara primeiro o nome da versão e, se for o mesmo, o build. Uma
  publicação sem build no rótulo (as antigas) só conta pelo nome.
  */
  bool get maisNovaQueInstalada =>
      maisNovaQue(versaoInstalada: versaoApp, buildInstalado: buildApp);

  bool maisNovaQue({required String versaoInstalada, int? buildInstalado}) {
    final nome = compararVersoes(versao, versaoInstalada);
    if (nome != 0) return nome > 0;
    final b = build;
    return b != null && buildInstalado != null && b > buildInstalado;
  }

  /// Identifica esta publicação, mudando também quando só o build muda.
  String get chave => build == null ? versao : '$versao+$build';

  String get rotulo => rotuloVersao(versao, revisao);
}

/*
Lê o rótulo do APK na release, por exemplo "CARNalyzer 1.2.2+16 (rev. 2)".
Devolve o build e a revisão, ou nulos quando o rótulo não tem essa
informação.
*/
({int? build, int? revisao}) lerRotuloApk(String? rotulo) {
  if (rotulo == null) return (build: null, revisao: null);
  final build = RegExp(r'\d+\.\d+\.\d+\+(\d+)').firstMatch(rotulo);
  final revisao = RegExp(
    r'rev[a-zãí.]*\s*(\d+)',
    caseSensitive: false,
  ).firstMatch(rotulo);
  return (
    build: build == null ? null : int.parse(build.group(1)!),
    revisao: revisao == null ? null : int.parse(revisao.group(1)!),
  );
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
    String? rotulo;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is Map &&
            '${asset['name']}'.toLowerCase().endsWith('.apk') &&
            asset['browser_download_url'] is String) {
          apk = asset['browser_download_url'] as String;
          tamanho = asset['size'] is int ? asset['size'] as int : null;
          rotulo = asset['label'] is String ? asset['label'] as String : null;
          break;
        }
      }
    }
    final infoApk = lerRotuloApk(rotulo);
    return VersaoPublicada(
      versao: (json['tag_name'] as String).replaceFirst(RegExp(r'^[vV]'), ''),
      build: infoApk.build,
      revisao: infoApk.revisao,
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
