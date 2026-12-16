import 'atualizacao_app.dart';

/// Um acontecimento de uma conexão com o ESP32.
class EventoConexao {
  final DateTime quando;
  final String meio;
  final String texto;

  const EventoConexao(this.quando, this.meio, this.texto);
}

/*
Registro técnico das últimas conexões com o ESP32, pelo USB e pelo
Bluetooth. Fica só na memória e guarda apenas dados do aparelho e da
conexão (chip, velocidades, se chegou JSON válido, erros e horários), para
a pessoa copiar e mandar quando algo não funciona no carro.
*/
class DiagnosticoConexao {
  DiagnosticoConexao._();
  static final DiagnosticoConexao instancia = DiagnosticoConexao._();

  static const limite = 200;

  final List<EventoConexao> _eventos = [];

  /// Permite fixar o relógio nos testes.
  DateTime Function() relogio = DateTime.now;

  List<EventoConexao> get eventos => List.unmodifiable(_eventos);

  void usb(String texto) => registrar('USB', texto);

  void bluetooth(String texto) => registrar('BLE', texto);

  void registrar(String meio, String texto) {
    _eventos.add(EventoConexao(relogio(), meio, texto));
    if (_eventos.length > limite) {
      _eventos.removeRange(0, _eventos.length - limite);
    }
  }

  void limpar() => _eventos.clear();

  /// Texto pronto para colar numa mensagem.
  String texto({String? plataforma}) {
    final linhas = <String>[
      'Diagnóstico CARNalyzer $rotuloVersaoApp (build $buildApp)',
      if (plataforma != null) plataforma,
      'Gerado em ${_data(relogio())}',
      '',
    ];
    if (_eventos.isEmpty) {
      linhas.add('Nenhuma conexão com o ESP32 desde que o app foi aberto.');
    } else {
      for (final e in _eventos) {
        linhas.add('${_hora(e.quando)} [${e.meio}] ${e.texto}');
      }
    }
    return linhas.join('\n');
  }

  static String _dois(int n) => n.toString().padLeft(2, '0');

  static String _hora(DateTime d) =>
      '${_dois(d.hour)}:${_dois(d.minute)}:${_dois(d.second)}';

  static String _data(DateTime d) =>
      '${_dois(d.day)}/${_dois(d.month)}/${d.year} ${_hora(d)}';
}
