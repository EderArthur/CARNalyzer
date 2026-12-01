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

  testWidgets('aceite dos termos devolve a resposta escolhida', (tester) async {
    RespostaTermos? resposta;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  resposta = await mostrarAceiteTermos(context),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Antes de começar'), findsOneWidget);
    expect(find.text('Li e concordo'), findsOneWidget);

    await tester.tap(find.text('Não li, mas concordo.'));
    await tester.pumpAndSettle();
    expect(resposta, RespostaTermos.naoLeu);
    expect(find.text('Antes de começar'), findsNothing);
  });
}
