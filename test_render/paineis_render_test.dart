import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:carnalyzer/main.dart';
import 'package:carnalyzer/models/esp32_telemetry.dart';
import 'package:carnalyzer/presentation/painel_customizado.dart';
import 'package:carnalyzer/presentation/painel_veiculo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/*
Renderiza todos os estilos do Modo Painel em PNG e lista textos fora do
lugar. Não faz parte da suíte normal. Para rodar, na pasta repo:
  flutter test test_render/paineis_render_test.dart
As imagens e o relatório ficam em build/render_paineis.
*/

/// Painéis montados com peças de estilos diferentes.
const _montados = [
  PainelMontado(
    nome: 'Precisão com giro amarelo',
    base: EstiloPainel.precisao,
    pecas: [null, null, PecaPainel(EstiloPainel.giroCentral, 3)],
  ),
  PainelMontado(
    nome: 'Giro com marfim',
    base: EstiloPainel.giroCentral,
    pecas: [
      PecaPainel(EstiloPainel.esportivo, 2, sinal: SinalPainel.combustivel),
      null,
      null,
      PecaPainel(EstiloPainel.precisao, 2),
    ],
  ),
  PainelMontado(
    nome: 'Pista misturada',
    base: EstiloPainel.linhaPerformance,
    pecas: [
      null,
      PecaPainel(EstiloPainel.esportivo, 1),
      PecaPainel(EstiloPainel.oitenta, 0),
      PecaPainel(EstiloPainel.muscle, 0, sinal: SinalPainel.temperatura),
    ],
  ),
];

const _tamanhos = {
  'paisagem': Size(873, 393),
  'retrato': Size(393, 873),
  'tela': Size(1500, 850),
};

Esp32Telemetry _simulada(int i) => Esp32Telemetry(
  speedKmh: 80 + 29 * (i % 10) / 10,
  rpm: 4200 + 767 * (i % 10) / 10,
  odometerKm: 14280 + i * .01,
  coolantTempC: 89,
  batteryVoltage: 13.7,
  availableSignals: {
    ...Esp32Telemetry.signalNames,
    ...Esp32Telemetry.optionalSignalNames.difference({
      'chargePercent',
      'avgEnergyKwh100Km',
    }),
  },
  fuelPercent: 68,
  oilPressureBar: 4.75,
  boostBar: .85,
  gear: '5',
  tripKm: .2,
  rangeKm: 385,
  avgEconomyKmL: 11.8,
  lights: const {
    'leftTurn': false,
    'rightTurn': false,
    'positionLights': true,
    'lowBeam': true,
    'highBeam': false,
    'charging': false,
    'oilPressure': false,
    'brake': false,
    'airbag': false,
    'checkEngine': false,
  },
);

Esp32Telemetry _real(int i) => Esp32Telemetry(
  speedKmh: 52 + i % 5,
  rpm: 2289,
  odometerKm: 14285,
  coolantTempC: 92,
  batteryVoltage: 14.2,
);

Future<void> _carregarFontes() async {
  // Roboto e ícones do próprio Flutter; se faltar, fontes do Windows.
  final arquivos = <File>[];
  final raiz = Platform.environment['FLUTTER_ROOT'];
  for (final caminho in [
    if (raiz != null) '$raiz/bin/cache/artifacts/material_fonts',
    'C:/Windows/Fonts',
  ]) {
    final pasta = Directory(caminho);
    if (pasta.existsSync()) {
      arquivos.addAll(pasta.listSync().whereType<File>());
    }
  }
  String nome(File f) => f.uri.pathSegments.last.toLowerCase();
  List<File> achar(List<String> nomes) {
    for (final alvo in nomes) {
      final achados = arquivos.where((f) => nome(f).startsWith(alvo)).toList();
      if (achados.isNotEmpty) return achados;
    }
    return const [];
  }

  final familias = {
    'Roboto': achar(['roboto-', 'segoeui', 'arial']),
    'sans-serif-condensed': achar([
      'robotocondensed',
      'bahnschrift',
      'roboto-',
      'segoeui',
    ]),
    'monospace': achar(['robotomono', 'consola', 'cour']),
    'MaterialIcons': achar(['materialicons-regular']),
  };
  for (final MapEntry(key: familia, value: lista) in familias.entries) {
    if (lista.isEmpty) continue;
    final loader = FontLoader(familia);
    for (final f in lista) {
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
  }
}

String _texto(WidgetTester tester, Finder f) =>
    tester.widget<RichText>(f).text.toPlainText().replaceAll('\n', ' ');

List<String> _analisar(WidgetTester tester) {
  final problemas = <String>[];
  final painel = find.byWidgetPredicate(
    (w) => w is PainelCustomizado || w is PainelVeiculo,
  );
  final slots = find.descendant(
    of: painel,
    matching: find.byWidgetPredicate(
      (w) => w is Positioned && w.child is! IgnorePointer,
    ),
  );
  final tela = Offset.zero & tester.view.physicalSize;
  final caixaPainel = tester.getRect(painel);
  if (!tela.inflate(1).contains(caixaPainel.topLeft) ||
      !tela.inflate(1).contains(caixaPainel.bottomRight)) {
    problemas.add('o painel não cabe inteiro na tela');
  }
  final retangulos = [
    for (var i = 0; i < slots.evaluate().length; i++)
      tester.getRect(slots.at(i)),
  ];
  for (var i = 0; i < retangulos.length; i++) {
    final textos = find.descendant(
      of: slots.at(i),
      matching: find.byType(RichText),
    );
    for (var t = 0; t < textos.evaluate().length; t++) {
      final caixa = tester.getRect(textos.at(t));
      if (caixa.isEmpty) continue;
      final texto = _texto(tester, textos.at(t));
      if (texto.trim().isEmpty) continue;
      final slot = retangulos[i].inflate(1);
      if (!slot.contains(caixa.topLeft) || !slot.contains(caixa.bottomRight)) {
        problemas.add('"$texto" sai do próprio instrumento');
      }
      for (var j = i + 1; j < retangulos.length; j++) {
        final inter = caixa.intersect(retangulos[j]);
        if (inter.width > 2 && inter.height > 2) {
          final cobre = inter.width * inter.height / (caixa.width * caixa.height);
          problemas.add(
            '"$texto" fica embaixo do instrumento ${j + 1} '
            '(${(cobre * 100).round()}% do texto coberto)',
          );
        }
      }
    }
  }
  final todos = find.descendant(of: painel, matching: find.byType(RichText));
  final caixas = [
    for (var i = 0; i < todos.evaluate().length; i++)
      (tester.getRect(todos.at(i)), _texto(tester, todos.at(i))),
  ];
  for (var a = 0; a < caixas.length; a++) {
    for (var b = a + 1; b < caixas.length; b++) {
      final (ra, ta) = caixas[a];
      final (rb, tb) = caixas[b];
      if (ta.trim().isEmpty || tb.trim().isEmpty) continue;
      final inter = ra.intersect(rb);
      if (inter.width > 2 && inter.height > 2) {
        problemas.add('textos sobrepostos: "$ta" e "$tb"');
      }
    }
  }
  return problemas;
}

void main() {
  final saida = Directory('build/render_paineis');
  final relatorio = StringBuffer();

  setUpAll(() async {
    if (saida.existsSync()) saida.deleteSync(recursive: true);
    saida.createSync(recursive: true);
    await _carregarFontes();
  });

  tearDownAll(() {
    File('${saida.path}/relatorio.txt').writeAsStringSync(relatorio.toString());
  });

  final casos = <(String, EscolhaPainel, String?)>[
    for (var i = 0; i < _montados.length; i++)
      ('montado-$i', EscolhaPainel.montado(i), null),
    for (final perfil in PerfilPainelVeiculo.values)
      ('veiculo-${perfil.name}', const EscolhaPainel.automatico(), perfil.name),
    for (final estilo in EstiloPainel.values)
      (estilo.name, EscolhaPainel.estilo(estilo), null),
  ];
  for (final (rotulo, escolha, marca) in casos) {
    testWidgets('render $rotulo', (tester) async {
      final cenarios = [
        for (final tamanho in _tamanhos.keys) ('sim', tamanho, _simulada),
        ('real', 'paisagem', _real),
      ];
      for (final (dados, tamanho, fonte) in cenarios) {
        tester.view.physicalSize = _tamanhos[tamanho]!;
        tester.view.devicePixelRatio = 1;
        final chave = GlobalKey();
        Widget app(Esp32Telemetry t) => MaterialApp(
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: chave,
            child: ModoDirecao(
              telemetry: t,
              statusText: 'SIMULAÇÃO • Dados fictícios',
              statusColor: Colors.orange,
              onSair: () {},
              escolha: escolha,
              marca: marca,
              versao: 'Impetus',
              ano: '2026',
              paineisMontados: _montados,
              onEscolhaChanged: (_) {},
            ),
          ),
        );
        final erros = <String>[];
        for (var i = 0; i < 40; i++) {
          await tester.pumpWidget(app(fonte(i)));
          final erro = tester.takeException();
          if (erro != null) erros.add('$erro'.split('\n').first);
        }
        final nome = '${rotulo}_${tamanho}_$dados';
        final problemas = [...erros.toSet(), ..._analisar(tester)];
        relatorio.writeln(
          problemas.isEmpty
              ? '$nome: ok'
              : '$nome:\n  - ${problemas.toSet().join('\n  - ')}',
        );
        final limite = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(chave),
        );
        final png = await tester.runAsync(() async {
          final imagem = await limite.toImage(pixelRatio: 1);
          final bytes = await imagem.toByteData(format: ui.ImageByteFormat.png);
          return bytes!.buffer.asUint8List();
        });
        File('${saida.path}/$nome.png').writeAsBytesSync(png!);
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }
}
