import 'dart:io';

import 'package:carnalyzer/services/atualizacao_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('versions are compared number by number', () {
    expect(compararVersoes('1.10.0', '1.2.0'), greaterThan(0));
    expect(compararVersoes('v1.0.0', '1.0.0'), 0);
    expect(compararVersoes('1.0.1', '1.0.0+5'), greaterThan(0));
    expect(compararVersoes('0.9', '1.0.0'), lessThan(0));
  });

  test('versaoApp e buildApp batem com o pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final versao = RegExp(
      r'^version:\s*(\S+)\+(\d+)',
      multiLine: true,
    ).firstMatch(pubspec)!;
    expect(versaoApp, versao.group(1));
    expect(buildApp, int.parse(versao.group(2)!));
  });

  test('o mesmo nome com build maior conta como atualização', () {
    const revisao = VersaoPublicada(
      versao: '1.2.2',
      build: 16,
      revisao: 2,
      linkPagina: '',
    );
    expect(
      revisao.maisNovaQue(versaoInstalada: '1.2.2', buildInstalado: 15),
      isTrue,
    );
    expect(
      revisao.maisNovaQue(versaoInstalada: '1.2.2', buildInstalado: 16),
      isFalse,
    );
    expect(
      revisao.maisNovaQue(versaoInstalada: '1.3.0', buildInstalado: 12),
      isFalse,
    );
    expect(revisao.rotulo, '1.2.2 (revisão 2)');
    expect(revisao.chave, '1.2.2+16');
  });

  test('publicação antiga sem build só conta pelo nome', () {
    const antiga = VersaoPublicada(versao: '1.2.1', linkPagina: '');
    expect(
      antiga.maisNovaQue(versaoInstalada: '1.2.1', buildInstalado: 14),
      isFalse,
    );
    expect(
      antiga.maisNovaQue(versaoInstalada: '1.2.0', buildInstalado: 13),
      isTrue,
    );
    expect(antiga.rotulo, '1.2.1');
    expect(antiga.chave, '1.2.1');
  });

  test('rótulo do APK informa build e revisão', () {
    final primeira = lerRotuloApk('CARNalyzer 1.2.2+15');
    expect(primeira.build, 15);
    expect(primeira.revisao, isNull);
    final segunda = lerRotuloApk('CARNalyzer 1.2.2+16 (rev. 2)');
    expect(segunda.build, 16);
    expect(segunda.revisao, 2);
    final semRotulo = lerRotuloApk(null);
    expect(semRotulo.build, isNull);
    expect(rotuloVersao('1.2.2', 1), '1.2.2');
    expect(rotuloVersao('1.2.2', 3), '1.2.2 (revisão 3)');
  });
}
