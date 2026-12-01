import 'dart:convert';

import 'package:carnalyzer/data/banco_dados_local.dart';
import 'package:carnalyzer/main.dart';
import 'package:carnalyzer/models/esp32_telemetry.dart';
import 'package:carnalyzer/presentation/painel_customizado.dart';
import 'package:carnalyzer/presentation/painel_veiculo.dart';
import 'package:carnalyzer/services/telemetry_simulator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  const leitura = Esp32Telemetry(
    speedKmh: 80,
    rpm: 3000,
    odometerKm: 14286,
    coolantTempC: 90,
    batteryVoltage: 14.1,
  );

  testWidgets('modo painel mostra o estilo escolhido e volta ao padrão', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    EscolhaPainel escolhido = const EscolhaPainel.estilo(
      EstiloPainel.esportivo,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => ModoDirecao(
            telemetry: leitura,
            statusText: 'SIMULAÇÃO',
            statusColor: Colors.orange,
            onSair: () {},
            escolha: escolhido,
            onEscolhaChanged: (escolha) => setState(() => escolhido = escolha),
          ),
        ),
      ),
    );
    expect(find.byType(PainelCustomizado), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Em paisagem a barra do app aparece ao deslizar da borda de cima.
    await tester.flingFrom(const Offset(640, 10), const Offset(0, 300), 1500);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Estilo do painel'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Painel original do CARNalyzer'));
    await tester.pumpAndSettle();
    expect(escolhido, const EscolhaPainel.padrao());
    expect(find.byType(PainelCustomizado), findsNothing);
    expect(find.text('VELOCIDADE'), findsOneWidget);
  });

  test('todos os estilos têm nome e só os inspirados citam referência', () {
    for (final estilo in EstiloPainel.values) {
      expect(estilo.rotulo.trim(), isNotEmpty);
    }
    expect(EstiloPainel.analogico.referencia, isNull);
    expect(EstiloPainel.giroCentral.referencia, isNotNull);
  });

  const basico = {
    'speedKmh': 50,
    'rpm': 2100,
    'odometerKm': 14286,
    'coolantTempC': 88,
    'batteryVoltage': 14.1,
  };

  test('dado real sem campos extras mantém os opcionais ausentes', () {
    final leituraPainel = leituraDoPainel(Esp32Telemetry.fromJson(basico));
    expect(leituraPainel.velocidade, 50);
    expect(leituraPainel.combustivelPercentual, isNull);
    expect(leituraPainel.pressaoOleoBar, isNull);
    expect(leituraPainel.marcha, isNull);
    expect(leituraPainel.indicadores, isEmpty);
  });

  test('tradução converte unidades e aceita os nomes da prévia', () {
    final telemetria = Esp32Telemetry.fromJson({
      ...basico,
      'avgConsumptionL100Km': 8,
      'boostMbar': 700,
      'gear': 0,
      'lights': {'esquerda': true, 'posicao': false, 'pisca_alerta': true},
    });
    final leituraPainel = leituraDoPainel(telemetria);
    expect(leituraPainel.consumoMedioKmL, closeTo(12.5, 1e-9));
    expect(leituraPainel.pressaoTurboBar, closeTo(0.7, 1e-9));
    expect(leituraPainel.marcha, 'N');
    expect(leituraPainel.indicadores, {
      IndicadorPainel.setaEsquerda: true,
      IndicadorPainel.luzesPosicao: false,
    });
  });

  test('simulador entrega combustível, óleo e luzes para os painéis', () {
    final pacote = TelemetrySimulator().nextPacket();
    final json = jsonDecode(utf8.decode(pacote)) as Map<String, dynamic>;
    final leituraPainel = leituraDoPainel(Esp32Telemetry.fromJson(json));
    expect(leituraPainel.combustivelPercentual, closeTo(68, 0.01));
    expect(leituraPainel.pressaoOleoBar, greaterThan(0));
    expect(leituraPainel.pressaoTurboBar, isNotNull);
    expect(leituraPainel.marcha, 'N');
    expect(leituraPainel.parcialKm, isNotNull);
    expect(leituraPainel.autonomiaKm, isNotNull);
    expect(leituraPainel.indicadores[IndicadorPainel.luzesPosicao], isTrue);
    expect(leituraPainel.indicadores, hasLength(IndicadorPainel.values.length));
  });

  test('escolha do painel é salva e lida de volta', () {
    for (final escolha in [
      const EscolhaPainel.automatico(),
      const EscolhaPainel.padrao(),
      const EscolhaPainel.estilo(EstiloPainel.giroCentral),
    ]) {
      expect(EscolhaPainel.ler(escolha.nomeSalvo), escolha);
    }
    expect(EscolhaPainel.ler(null), const EscolhaPainel.automatico());
  });

  testWidgets('modo automático abre o painel de cada veículo no app simulado', (
    tester,
  ) async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final db = (await tester.runAsync(
      () => BancoDadosLocal.abrir(caminho: inMemoryDatabasePath),
    ))!;
    await tester.pumpWidget(
      MaterialApp(
        home: ShellPrincipal(
          isDarkMode: true,
          onThemeChanged: (_) {},
          bancoDados: db,
          logsIniciais: const [],
          iniciarSimulacao: true,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    Future<void> escolherVeiculo(String nome) async {
      await tester.tap(find.text('Veículo'));
      await tester.pumpAndSettle();
      final seletor = find.byType(DropdownButton<String>).first;
      await tester.ensureVisible(seletor);
      await tester.tap(seletor);
      await tester.pumpAndSettle();
      await tester.tap(find.text(nome).last);
      await tester.pumpAndSettle();
    }

    Future<void> abrirModoPainel() async {
      await tester.tap(find.text('Telemetria'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modo Painel'));
      await tester.pumpAndSettle();
    }

    Future<void> sairModoPainel() async {
      await tester.tap(find.byTooltip('Sair do Modo Painel'));
      await tester.pumpAndSettle();
    }

    for (final (nome, perfil) in [
      ('Pulse', PerfilPainelVeiculo.pulse),
      ('Toro', PerfilPainelVeiculo.toro),
      ('Compass', PerfilPainelVeiculo.compass),
      ('Fastback', PerfilPainelVeiculo.fastback),
    ]) {
      await escolherVeiculo(nome);
      await abrirModoPainel();
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.byWidgetPredicate((w) => w is PainelVeiculo && w.perfil == perfil),
        findsOneWidget,
        reason: 'o automático deveria abrir o painel do $nome',
      );
      expect(find.text('Automático'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await sairModoPainel();
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.fechar);
  });

  testWidgets('veículo sem painel próprio usa o painel padrão no automático', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ModoDirecao(
          telemetry: leitura,
          statusText: 'SIMULAÇÃO',
          statusColor: Colors.orange,
          onSair: () {},
          marca: 'Ka',
          onEscolhaChanged: (_) {},
        ),
      ),
    );
    expect(find.byType(PainelVeiculo), findsNothing);
    expect(find.byType(PainelCustomizado), findsNothing);
    expect(find.text('VELOCIDADE'), findsOneWidget);
  });

  testWidgets('fora do modo Entusiasta a galeria só tem Automático e Padrão', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: ModoDirecao(
          telemetry: leitura,
          statusText: 'SIMULAÇÃO',
          statusColor: Colors.orange,
          onSair: () {},
          onEscolhaChanged: (_) {},
          modoEntusiasta: false,
        ),
      ),
    );
    await tester.flingFrom(const Offset(640, 10), const Offset(0, 300), 1500);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Automático'), findsWidgets);
    expect(find.text('Padrão'), findsOneWidget);
    expect(find.text('Criar painel'), findsNothing);
    expect(find.text(EstiloPainel.giroCentral.rotulo), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
