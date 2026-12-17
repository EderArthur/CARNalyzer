import 'package:carnalyzer/services/aviso_versao.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resumo junta só os títulos em negrito', () {
    const notas = '''## Novidades
- **Copiar diagnóstico:** em Veículo, o botão copia um resumo técnico.

## Melhorias
- **Cabo USB mais robusto:** o app descobre sozinho a velocidade.
- Item sem título em negrito.
- **Atualizar o app pelo Sobre:** a seção agora se chama Atualizar o app.

## Como instalar ou atualizar
- **Primeira instalação:** abra a página de download.
''';
    expect(
      resumoNovidades(notas),
      'Copiar diagnóstico, Cabo USB mais robusto e Atualizar o app pelo Sobre',
    );
  });

  test('resumo limita a quantidade e avisa o resto', () {
    final notas = [
      for (var i = 1; i <= 6; i++) '- **Item $i:** detalhe',
    ].join('\n');
    expect(resumoNovidades(notas), 'Item 1, Item 2, Item 3, Item 4 e mais 2');
  });

  test('sem títulos em negrito o resumo fica vazio', () {
    expect(resumoNovidades('- Correção pequena.\n'), '');
    expect(resumoNovidades('- **Só um:** detalhe'), 'Só um');
  });
}
