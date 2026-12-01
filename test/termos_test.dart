import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:carnalyzer/main.dart';

void main() {
  test('termos de uso cobrem segurança e privacidade', () {
    final titulos = secoesTermosUso.map((secao) => secao.$1).join(' ');
    expect(secoesTermosUso, isNotEmpty);
    expect(titulos, contains('Uso seguro'));
    expect(titulos, contains('Dados e privacidade'));
  });

  testWidgets('cartão abre a página de termos de uso', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CartaoTermos())),
    );

    await tester.tap(find.text('Termos de uso'));
    await tester.pumpAndSettle();

    expect(find.byType(PaginaTermos), findsOneWidget);
    expect(find.textContaining('Última atualização'), findsOneWidget);
  });
}
