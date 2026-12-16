import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:carnalyzer/data/banco_dados_local.dart';
import 'package:carnalyzer/main.dart';
import 'package:carnalyzer/presentation/anuncios/banner_piloto.dart';
import 'package:carnalyzer/services/anuncios_config.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('banner só em Logs e Sobre e nunca durante uma gravação', () {
    for (var aba = 0; aba < 4; aba++) {
      expect(
        bannerPermitido(aba: aba, gravando: false),
        aba == 2 || aba == 3,
        reason: 'aba $aba',
      );
      expect(bannerPermitido(aba: aba, gravando: true), isFalse);
    }
  });

  test('piloto usa só o bloco de teste e anúncios reais ficam desligados', () {
    expect(anunciosReaisLigados, isFalse);
    expect(usuarioPro, isFalse);
    expect(idBannerAndroid, idBannerTesteAndroid);
    expect(idBannerTesteAndroid, startsWith('ca-app-pub-3940256099942544/'));
  });

  testWidgets('cada aba liga ou desliga o banner no fim da página', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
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

    bool visivel() => tester
        .widgetList<BannerPiloto>(
          find.byType(BannerPiloto, skipOffstage: false),
        )
        .any((banner) => banner.visivel);

    // Abre na Telemetria, sem anúncio.
    expect(visivel(), isFalse);
    for (final (aba, esperado) in [
      ('Logs', true),
      ('Sobre', true),
      ('Veículo', false),
      ('Telemetria', false),
    ]) {
      await tester.tap(find.widgetWithText(NavigationDestination, aba));
      await tester.pumpAndSettle();
      expect(visivel(), esperado, reason: aba);
    }
    // Sem anúncio carregado (teste), o banner não ocupa espaço.
    await tester.tap(find.widgetWithText(NavigationDestination, 'Logs'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSize(find.byType(BannerPiloto, skipOffstage: false).first)
          .height,
      0,
    );
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 6));
  });
}
