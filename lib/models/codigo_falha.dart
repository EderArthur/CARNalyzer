/// Código de falha de diagnóstico (DTC) no padrão OBD-II (SAE J2012).
class CodigoFalha {
  final String codigo;

  const CodigoFalha(this.codigo);

  /// Sistema indicado pela letra inicial do código.
  String get sistema => switch (codigo.isEmpty ? '' : codigo[0]) {
    'P' => 'Motor e transmissão',
    'C' => 'Chassi',
    'B' => 'Carroceria',
    'U' => 'Rede de comunicação',
    _ => 'Desconhecido',
  };

  /// Genérico (definido pela norma) ou específico do fabricante.
  bool get generico => codigo.length > 1 && codigo[1] == '0';

  String get descricao =>
      _descricoes[codigo] ??
      (generico
          ? 'Código genérico sem descrição cadastrada no app.'
          : 'Código específico do fabricante. Consulte o manual de serviço.');

  /// Converte a resposta do modo 03 do OBD-II (2 bytes por código) em
  /// códigos como "P0301". Pares 00 00 indicam ausência de código.
  static List<CodigoFalha> decodificarModo03(List<int> bytes) {
    const letras = ['P', 'C', 'B', 'U'];
    final codigos = <CodigoFalha>[];
    for (var i = 0; i + 1 < bytes.length; i += 2) {
      final a = bytes[i], b = bytes[i + 1];
      if (a == 0 && b == 0) continue;
      final texto =
          '${letras[(a >> 6) & 0x3]}'
          '${(a >> 4) & 0x3}'
          '${(a & 0xF).toRadixString(16)}'
          '${(b >> 4).toRadixString(16)}'
          '${(b & 0xF).toRadixString(16)}';
      codigos.add(CodigoFalha(texto.toUpperCase()));
    }
    return codigos;
  }

  static const _descricoes = {
    'P0100': 'Circuito do sensor de fluxo de ar (MAF)',
    'P0101': 'Sensor de fluxo de ar (MAF) fora da faixa esperada',
    'P0110': 'Circuito do sensor de temperatura do ar de admissão',
    'P0115': 'Circuito do sensor de temperatura do líquido de arrefecimento',
    'P0116': 'Sensor de temperatura do arrefecimento fora da faixa',
    'P0117': 'Sensor de temperatura do arrefecimento com sinal baixo',
    'P0118': 'Sensor de temperatura do arrefecimento com sinal alto',
    'P0120': 'Circuito do sensor de posição da borboleta (TPS)',
    'P0128': 'Temperatura do arrefecimento abaixo da do termostato',
    'P0130': 'Circuito da sonda lambda (banco 1, sensor 1)',
    'P0171': 'Mistura muito pobre (banco 1)',
    'P0172': 'Mistura muito rica (banco 1)',
    'P0300': 'Falha de ignição aleatória ou em vários cilindros',
    'P0301': 'Falha de ignição no cilindro 1',
    'P0302': 'Falha de ignição no cilindro 2',
    'P0303': 'Falha de ignição no cilindro 3',
    'P0304': 'Falha de ignição no cilindro 4',
    'P0325': 'Circuito do sensor de detonação',
    'P0335': 'Circuito do sensor de posição do virabrequim',
    'P0340': 'Circuito do sensor de posição do comando de válvulas',
    'P0401': 'Fluxo insuficiente da recirculação de gases (EGR)',
    'P0420': 'Eficiência do catalisador abaixo do limite (banco 1)',
    'P0440': 'Sistema de controle de emissões evaporativas',
    'P0442': 'Pequeno vazamento no sistema evaporativo',
    'P0455': 'Grande vazamento no sistema evaporativo',
    'P0500': 'Sensor de velocidade do veículo',
    'P0505': 'Sistema de controle da marcha lenta',
    'P0562': 'Tensão do sistema baixa',
    'P0563': 'Tensão do sistema alta',
    'P0600': 'Falha na comunicação serial',
    'P0700': 'Falha no sistema de controle da transmissão',
    'U0100': 'Perda de comunicação com o módulo do motor (ECM/PCM)',
    'U0121': 'Perda de comunicação com o módulo do ABS',
    'U0155': 'Perda de comunicação com o painel de instrumentos',
    'C0035': 'Circuito do sensor de velocidade da roda dianteira esquerda',
    'B0001': 'Circuito de acionamento do airbag do motorista',
  };
}
