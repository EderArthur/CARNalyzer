import 'package:carnalyzer/models/codigo_falha.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mode 03 bytes are decoded into DTC codes', () {
    final codes = CodigoFalha.decodificarModo03([
      0x03, 0x01, // P0301
      0x04, 0x20, // P0420
      0xC1, 0x00, // U0100
      0x00, 0x00, // vazio
    ]);
    expect(codes.map((c) => c.codigo), ['P0301', 'P0420', 'U0100']);
    expect(codes.first.descricao, contains('cilindro 1'));
    expect(codes.last.sistema, 'Rede de comunicação');
  });

  test('manufacturer specific codes get a generic hint', () {
    const code = CodigoFalha('P1234');
    expect(code.generico, isFalse);
    expect(code.descricao, contains('fabricante'));
  });
}
