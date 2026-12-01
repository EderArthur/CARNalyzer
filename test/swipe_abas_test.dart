import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:carnalyzer/data/banco_dados_local.dart';
import 'package:carnalyzer/main.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  int abaAtual(WidgetTester tester) => tester
      .widget<IndexedStack>(
        find
            .descendant(
              of: find.byType(SelectionArea),
              matching: find.byType(IndexedStack),
            )
            .first,
      )
      .index!;

  testWidgets('arrastar para o lado troca de aba no celular', (tester) async {
    // Tela e sensibilidade de toque parecidas com as de um celular Android.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    tester.view.gestureSettings = const GestureSettings(
      physicalTouchSlop: 8 * 2.75,
    );
    addTearDown(tester.view.reset);

    final database = await tester.runAsync(
      () => BancoDadosLocal.abrir(caminho: inMemoryDatabasePath),
    );
    if (database == null) {
      throw StateError('SQLite test database did not open.');
    }

    await tester.pumpWidget(
      MaterialApp(
        home: ShellPrincipal(
          isDarkMode: true,
          onThemeChanged: (_) {},
          bancoDados: database,
          logsIniciais: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(abaAtual(tester), 1);

    // Dedo para a esquerda, com uma leve inclinação como no polegar.
    await tester.flingFrom(
      const Offset(300, 420),
      const Offset(-220, 30),
      1200,
    );
    await tester.pumpAndSettle();
    expect(abaAtual(tester), 2);

    await tester.flingFrom(const Offset(80, 420), const Offset(220, -30), 1200);
    await tester.pumpAndSettle();
    expect(abaAtual(tester), 1);
    expect(tester.takeException(), isNull);

    // Deixa o botão do Modo Painel terminar de sumir antes de encerrar.
    await tester.pump(const Duration(seconds: 6));
  });
}
