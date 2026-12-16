import 'dart:io';
import 'dart:ui' as ui;

import 'package:carnalyzer/data/banco_dados_local.dart';
import 'package:carnalyzer/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/*
Renderiza a Telemetria Simples com as cores do painel do Fastback, para
conferir os cartões sem abrir o app. Não faz parte da suíte normal.
A imagem fica em build/render_paineis/simples_fastback.png.
*/
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('render telemetria simples', (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final database = await tester.runAsync(
      () => BancoDadosLocal.abrir(caminho: inMemoryDatabasePath),
    );
    final chave = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: chave,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ShellPrincipal(
            isDarkMode: true,
            onThemeChanged: (_) {},
            bancoDados: database!,
            logsIniciais: const [],
          ),
        ),
      ),
    );
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final limite = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(chave),
    );
    final png = await tester.runAsync(() async {
      final imagem = await limite.toImage(pixelRatio: 2.75);
      final bytes = await imagem.toByteData(format: ui.ImageByteFormat.png);
      return bytes!.buffer.asUint8List();
    });
    final saida = Directory('build/render_paineis')..createSync(recursive: true);
    File('${saida.path}/simples_fastback.png').writeAsBytesSync(png!);
    await tester.pump(const Duration(seconds: 6));
  });
}
