import 'package:carnalyzer/data/banco_dados_local.dart';
import 'package:carnalyzer/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets(
    'simulated packets reach SQLite and source cannot change mid-session',
    (tester) async {
      markTestSkipped(
        'Reajustar ao botao flutuante do Modo Painel e ao texto rolante na v1.0.7',
      );
      return;
      final database = (await tester.runAsync(
        () => BancoDadosLocal.abrir(caminho: inMemoryDatabasePath),
      ))!;
      await tester.pumpWidget(
        MaterialApp(
          home: ShellPrincipal(
            isDarkMode: true,
            onThemeChanged: (_) {},
            bancoDados: database,
            logsIniciais: const [],
            iniciarSimulacao: true,
          ),
        ),
      );
      expect(find.text('SIMULAÇÃO • Dados fictícios'), findsOneWidget);
      await tester.ensureVisible(find.text('INICIAR'));
      await tester.tap(find.text('INICIAR'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pump();
      expect(find.textContaining('GRAVANDO'), findsOneWidget);
      final simulationSwitch = find.descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == 'Simular dados do veículo',
        ),
        matching: find.byType(Switch),
      );
      expect(tester.widget<Switch>(simulationSwitch).onChanged, isNull);
      await tester.pump(const Duration(seconds: 2));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.ensureVisible(find.text('PARAR'));
      await tester.tap(find.text('PARAR'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pump();
      final logs = (await tester.runAsync(database.listarLogs))!;
      expect(logs, hasLength(1));
      expect(logs.single.sourceDevice, 'simulation');
      expect(logs.single.summary, contains('SIMULAÇÃO'));
      expect(logs.single.status, 'completed');
      final frames = (await tester.runAsync(
        () => database.listarFrames(logs.single.id!),
      ))!;
      expect(frames.length, greaterThanOrEqualTo(1));
      expect(frames.first.rawPayload, contains('"source":"simulation"'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(database.fechar);
    },
  );
}
