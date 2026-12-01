import 'dart:convert';

import 'package:carnalyzer/main.dart';
import 'package:carnalyzer/presentation/painel_customizado.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const misturado = PainelMontado(
    nome: 'Teste',
    base: EstiloPainel.giroCentral,
    pecas: [
      PecaPainel(EstiloPainel.esportivo, 2),
      null,
      null,
      PecaPainel(EstiloPainel.precisao, 2),
    ],
  );

  test('catálogo tem peças válidas de todos os estilos com composição', () {
    final catalogo = PecaPainel.catalogo();
    expect(catalogo, isNotEmpty);
    expect(catalogo.every((peca) => peca.valida), isTrue);
    expect(
      catalogo.map((peca) => peca.origem).toSet(),
      PainelMontado.basesDisponiveis.toSet(),
    );
  });

  test('painel montado é salvo e lido de volta', () {
    final lido = PainelMontado.fromJson(
      jsonDecode(jsonEncode(misturado.toJson())),
    )!;
    expect(lido.nome, 'Teste');
    expect(lido.base, EstiloPainel.giroCentral);
    expect(lido.pecaDoEspaco(0), const PecaPainel(EstiloPainel.esportivo, 2));
    expect(lido.pecaDoEspaco(1), const PecaPainel(EstiloPainel.giroCentral, 1));
    expect(lido.pecaDoEspaco(3), const PecaPainel(EstiloPainel.precisao, 2));
  });

  test('a peça só mostra sinais que o formato dela aceita', () {
    const marcha = PecaPainel(EstiloPainel.esportivo, 1);
    expect(marcha.sinaisCompativeis, [SinalPainel.marcha]);
    expect(marcha.comSinal(SinalPainel.giro).valida, isFalse);
    const ponteiro = PecaPainel(EstiloPainel.esportivo, 0);
    expect(
      ponteiro.comSinal(SinalPainel.temperatura).sinalAtual,
      SinalPainel.temperatura,
    );
    expect(
      PecaPainel.fromJson({
        'origem': 'esportivo',
        'indice': 1,
        'sinal': 'giro',
      }),
      isNull,
    );
  });

  test('voltar à peça original não guarda troca', () {
    final painel = misturado.comPeca(
      0,
      const PecaPainel(EstiloPainel.giroCentral, 0),
    );
    expect(painel.pecas[0], isNull);
  });

  test('escolha de painel montado é salva e lida de volta', () {
    expect(
      EscolhaPainel.ler(const EscolhaPainel.montado(2).nomeSalvo),
      const EscolhaPainel.montado(2),
    );
  });

  testWidgets('painel montado desenha peças de estilos diferentes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PainelCustomizado(
              estilo: EstiloPainel.giroCentral,
              montagem: misturado,
              destaqueEspaco: 3,
              leitura: LeituraPainel(
                velocidade: 90,
                rpm: 3000,
                temperatura: 90,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Teste'), findsOneWidget);
  });

  testWidgets('montador troca a peça de um espaço e salva', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Object? resultado;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                resultado = await Navigator.of(context).push(
                  MaterialPageRoute<Object>(
                    builder: (_) => const MontadorPainel(
                      inicial: PainelMontado(
                        nome: 'Meu',
                        base: EstiloPainel.precisao,
                      ),
                    ),
                  ),
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3. Mostrador marfim'));
    await tester.pumpAndSettle();
    expect(find.text('Trocar peça'), findsOneWidget);
    await tester.tap(find.text('Mostrador amarelo').first);
    await tester.pumpAndSettle();
    expect(find.text('3. Mostrador amarelo'), findsOneWidget);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    final painel = (resultado as dynamic).painel as PainelMontado;
    expect(
      painel.pecaDoEspaco(2),
      const PecaPainel(EstiloPainel.giroCentral, 3),
    );
    expect(tester.takeException(), isNull);
  });
}
