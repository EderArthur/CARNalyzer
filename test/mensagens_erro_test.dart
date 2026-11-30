import 'package:carnalyzer/services/mensagens_erro.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cancelled device chooser gets a friendly hint', () {
    const error =
        'UserCancelledDialogError: User cancelled the requestDevice() chooser.';
    expect(MensagensErro.foiCancelado(error), isTrue);
    expect(MensagensErro.bluetooth(error), contains('Bluetooth'));
    expect(MensagensErro.bluetooth(error), isNot(contains('requestDevice')));
  });

  test('bluetooth turned off and missing permission are explained', () {
    expect(
      MensagensErro.bluetooth(
        'NotFoundError: Bluetooth adapter not available.',
      ),
      contains('desligado'),
    );
    expect(
      MensagensErro.bluetooth('PlatformException(permission denied)'),
      contains('permissão'),
    );
  });

  test('format errors keep their own message', () {
    expect(
      MensagensErro.geral(const FormatException('O arquivo está vazio.')),
      'O arquivo está vazio.',
    );
    expect(MensagensErro.geral(StateError('x')), contains('Tente novamente'));
  });
}
