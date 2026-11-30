/// Converte erros técnicos em mensagens que qualquer usuário entende.
///
/// O erro original continua sendo registrado com `debugPrint` por quem chama;
/// aqui só se decide o que aparece na tela.
class MensagensErro {
  const MensagensErro._();

  static String _texto(Object error) => error.toString().toLowerCase();

  static bool _tem(String texto, List<String> trechos) =>
      trechos.any(texto.contains);

  /// O usuário fechou a janela de escolha de dispositivo sem escolher nada.
  static bool foiCancelado(Object error) => _tem(_texto(error), [
    'usercancelled',
    'user cancelled',
    'cancelled the requestdevice',
  ]);

  static String bluetooth(Object error) {
    final t = _texto(error);
    if (foiCancelado(error)) {
      return 'Nenhum dispositivo foi selecionado. Se o Bluetooth estiver '
          'desligado, ligue-o e toque em Buscar dispositivos novamente.';
    }
    if (_tem(t, ['not supported', 'notsupported', 'unsupported'])) {
      return 'Este navegador não é compatível com Bluetooth. '
          'Use o Google Chrome ou o Microsoft Edge.';
    }
    if (_tem(t, [
      'adapter',
      'powered off',
      'poweredoff',
      'bluetooth is off',
      'bluetooth off',
      'turned off',
      'not available',
      'unavailable',
    ])) {
      return 'O Bluetooth está desligado ou indisponível. '
          'Ligue o Bluetooth do aparelho e tente de novo.';
    }
    if (_tem(t, ['permission', 'notallowed', 'securityerror', 'denied'])) {
      return 'O app não tem permissão para usar o Bluetooth. '
          'Libere a permissão nas configurações e tente de novo.';
    }
    if (_tem(t, ['timeout', 'timed out'])) {
      return 'O ESP32 demorou para responder. '
          'Verifique se ele está ligado e perto do aparelho.';
    }
    if (_tem(t, ['service', 'characteristic'])) {
      return 'O dispositivo escolhido não parece ser o ESP32 do CARNalyzer. '
          'Verifique se o firmware correto está instalado.';
    }
    if (_tem(t, ['gatt', 'networkerror', 'disconnect', 'connection'])) {
      return 'A conexão com o ESP32 falhou. '
          'Aproxime o aparelho do ESP32 e tente de novo.';
    }
    return 'Ocorreu um problema com o Bluetooth. '
        'Verifique se o ESP32 está ligado e tente de novo.';
  }

  static String geral(Object error) {
    if (error is FormatException && error.message.trim().isNotEmpty) {
      return error.message;
    }
    final t = _texto(error);
    if (_tem(t, ['quota', 'no space', 'disk full', 'storage full'])) {
      return 'Não há espaço suficiente no aparelho.';
    }
    if (_tem(t, ['permission', 'denied', 'notallowed'])) {
      return 'O app não tem permissão para acessar esse arquivo.';
    }
    if (_tem(t, ['sqlite', 'database', 'databaseexception'])) {
      return 'O banco de dados local apresentou um problema. '
          'Feche e abra o app novamente.';
    }
    return 'Tente novamente. Se o problema continuar, reinicie o app.';
  }
}
