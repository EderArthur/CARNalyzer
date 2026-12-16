import 'dart:math' as math;

import 'package:flutter/widgets.dart';

enum _Arranjo {
  esportivo,
  analogico,
  digital,
  retro,
  dupla,
  panorama,
  alto,
  orbita,
  pista,
  giro,
  viagem,
}

enum _Acabamento {
  moldura,
  canto,
  discreto,
  malha,
  fosforo,
  faixa,
  trilha,
  recorte,
}

enum _Aro { liso, circular, duplo, facetado }

enum _Sinal { speed, rpm, temp, fuel, battery, oil, boost, gear, history }

enum _Formato {
  small,
  sun,
  needle,
  ramp,
  blade,
  gear,
  iron,
  ivory,
  led,
  plain,
  arc,
  history,
  seven,
  ring,
  orbital,
  cobalt,
}

class _Posicao {
  const _Posicao(
    this.sinal,
    this.formato,
    this.x,
    this.y,
    this.largura,
    this.altura, {
    this.origem,
  });
  final _Sinal sinal;
  final _Formato formato;
  final double x, y, largura, altura;

  /// Estilo de onde a peça veio, quando ela foi trocada no montador.
  final EstiloPainel? origem;
}

// INICIO COMPOSICOES
const _composicoes = <EstiloPainel, List<_Posicao>>{
  EstiloPainel.esportivo: [
    _Posicao(_Sinal.rpm, _Formato.needle, 3, 3, 40, 92),
    _Posicao(_Sinal.gear, _Formato.gear, 43, 12, 14, 48),
    _Posicao(_Sinal.fuel, _Formato.iron, 42, 65, 16, 32),
    _Posicao(_Sinal.speed, _Formato.needle, 57, 3, 40, 92),
  ],
  EstiloPainel.giroCentral: [
    _Posicao(_Sinal.temp, _Formato.small, 1, 5, 20, 33),
    _Posicao(_Sinal.oil, _Formato.small, 3, 36, 19, 31),
    _Posicao(_Sinal.fuel, _Formato.small, 1, 65, 20, 32),
    _Posicao(_Sinal.rpm, _Formato.sun, 23, 0, 48, 98),
    _Posicao(_Sinal.speed, _Formato.needle, 69, 12, 30, 82),
  ],
  EstiloPainel.corteAngular: [
    _Posicao(_Sinal.rpm, _Formato.ramp, 2, 3, 96, 35),
    _Posicao(_Sinal.speed, _Formato.blade, 3, 38, 47, 58),
    _Posicao(_Sinal.gear, _Formato.gear, 51, 38, 15, 57),
    _Posicao(_Sinal.temp, _Formato.iron, 68, 41, 29, 26),
    _Posicao(_Sinal.fuel, _Formato.iron, 68, 69, 29, 26),
  ],
  EstiloPainel.precisao: [
    _Posicao(_Sinal.fuel, _Formato.small, 0, 35, 17, 51),
    _Posicao(_Sinal.speed, _Formato.needle, 12, 12, 27, 77),
    _Posicao(_Sinal.rpm, _Formato.ivory, 36, 1, 35, 96),
    _Posicao(_Sinal.temp, _Formato.small, 68, 17, 18, 64),
    _Posicao(_Sinal.battery, _Formato.small, 83, 39, 16, 46),
  ],
  EstiloPainel.faixaTrack: [
    _Posicao(_Sinal.rpm, _Formato.led, 1, 10, 97, 23),
    _Posicao(_Sinal.speed, _Formato.plain, 4, 36, 40, 51),
    _Posicao(_Sinal.gear, _Formato.gear, 45, 40, 17, 44),
    _Posicao(_Sinal.temp, _Formato.iron, 64, 39, 31, 22),
    _Posicao(_Sinal.fuel, _Formato.iron, 64, 67, 31, 22),
  ],
  EstiloPainel.granTurismo: [
    _Posicao(_Sinal.rpm, _Formato.arc, 1, 3, 63, 83),
    _Posicao(_Sinal.speed, _Formato.blade, 61, 10, 37, 52),
    _Posicao(_Sinal.temp, _Formato.iron, 64, 65, 32, 24),
    _Posicao(_Sinal.fuel, _Formato.iron, 8, 80, 40, 17),
  ],
  EstiloPainel.curvaSprint: [
    _Posicao(_Sinal.speed, _Formato.blade, 2, 33, 29, 62),
    _Posicao(_Sinal.rpm, _Formato.ramp, 30, 1, 67, 42),
    _Posicao(_Sinal.gear, _Formato.gear, 35, 44, 20, 51),
    _Posicao(_Sinal.temp, _Formato.iron, 62, 47, 35, 23),
    _Posicao(_Sinal.fuel, _Formato.iron, 62, 72, 35, 23),
  ],
  EstiloPainel.dadosPista: [
    _Posicao(_Sinal.speed, _Formato.small, 1, 0, 17, 51),
    _Posicao(_Sinal.rpm, _Formato.needle, 16, 0, 26, 64),
    _Posicao(_Sinal.temp, _Formato.small, 2, 52, 16, 44),
    _Posicao(_Sinal.battery, _Formato.small, 19, 63, 20, 34),
    _Posicao(_Sinal.history, _Formato.history, 44, 8, 54, 80),
  ],
  EstiloPainel.oitenta: [
    _Posicao(_Sinal.speed, _Formato.seven, 2, 13, 47, 69),
    _Posicao(_Sinal.rpm, _Formato.led, 52, 13, 45, 31),
    _Posicao(_Sinal.temp, _Formato.led, 52, 51, 22, 35),
    _Posicao(_Sinal.fuel, _Formato.led, 76, 51, 21, 35),
  ],
  EstiloPainel.muscle: [
    _Posicao(_Sinal.rpm, _Formato.needle, 1, 5, 40, 89),
    _Posicao(_Sinal.gear, _Formato.gear, 42, 14, 16, 44),
    _Posicao(_Sinal.temp, _Formato.iron, 40, 61, 20, 33),
    _Posicao(_Sinal.speed, _Formato.needle, 60, 5, 39, 89),
  ],
  EstiloPainel.duplaAmbar: [
    _Posicao(_Sinal.speed, _Formato.needle, 4, 2, 43, 89),
    _Posicao(_Sinal.rpm, _Formato.needle, 53, 2, 43, 89),
    _Posicao(_Sinal.gear, _Formato.gear, 45, 30, 10, 29),
    _Posicao(_Sinal.temp, _Formato.iron, 12, 88, 29, 11),
    _Posicao(_Sinal.fuel, _Formato.iron, 60, 88, 29, 11),
  ],
  EstiloPainel.panoramico: [
    _Posicao(_Sinal.speed, _Formato.arc, 1, 13, 27, 75),
    _Posicao(_Sinal.history, _Formato.history, 28, 6, 44, 83),
    _Posicao(_Sinal.rpm, _Formato.arc, 72, 13, 27, 75),
  ],
  EstiloPainel.linhaPerformance: [
    _Posicao(_Sinal.rpm, _Formato.arc, 12, 0, 76, 73),
    // Quadro da marcha abaixo do "rpm" do arco, com a mesma base.
    _Posicao(_Sinal.gear, _Formato.gear, 43, 58, 14, 39),
    _Posicao(_Sinal.speed, _Formato.plain, 3, 59, 35, 38),
    _Posicao(_Sinal.temp, _Formato.iron, 63, 61, 33, 31),
  ],
  EstiloPainel.etapaRali: [
    _Posicao(_Sinal.rpm, _Formato.led, 5, 1, 90, 24),
    _Posicao(_Sinal.gear, _Formato.gear, 4, 31, 16, 59),
    _Posicao(_Sinal.speed, _Formato.blade, 24, 31, 47, 62),
    _Posicao(_Sinal.temp, _Formato.iron, 74, 33, 23, 28),
    _Posicao(_Sinal.fuel, _Formato.iron, 74, 64, 23, 28),
  ],
  EstiloPainel.faixaVermelha: [
    _Posicao(_Sinal.rpm, _Formato.ramp, 3, 2, 94, 46),
    _Posicao(_Sinal.temp, _Formato.iron, 3, 55, 20, 32),
    _Posicao(_Sinal.speed, _Formato.blade, 25, 50, 48, 48),
    _Posicao(_Sinal.gear, _Formato.gear, 76, 51, 20, 47),
  ],
  EstiloPainel.faixaUrbana: [
    _Posicao(_Sinal.speed, _Formato.ring, 4, 8, 38, 82),
    _Posicao(_Sinal.gear, _Formato.gear, 43, 31, 14, 38),
    _Posicao(_Sinal.rpm, _Formato.ring, 58, 8, 38, 82),
  ],
  EstiloPainel.orbital: [
    _Posicao(_Sinal.temp, _Formato.small, 4, 33, 23, 47),
    _Posicao(_Sinal.speed, _Formato.orbital, 24, 0, 52, 100),
    _Posicao(_Sinal.fuel, _Formato.small, 73, 31, 23, 49),
  ],
  EstiloPainel.linhaAlta: [
    _Posicao(_Sinal.rpm, _Formato.arc, 1, 14, 31, 54),
    _Posicao(_Sinal.speed, _Formato.plain, 34, 4, 32, 53),
    _Posicao(_Sinal.temp, _Formato.arc, 69, 14, 30, 54),
    _Posicao(_Sinal.fuel, _Formato.iron, 34, 62, 32, 27),
  ],
  EstiloPainel.urbano: [
    _Posicao(_Sinal.history, _Formato.history, 2, 10, 37, 65),
    _Posicao(_Sinal.speed, _Formato.blade, 43, 4, 51, 66),
    _Posicao(_Sinal.fuel, _Formato.iron, 3, 77, 36, 19),
    _Posicao(_Sinal.rpm, _Formato.led, 44, 72, 51, 23),
  ],
  EstiloPainel.ritmoN: [
    _Posicao(_Sinal.rpm, _Formato.cobalt, 20, 1, 59, 96),
    _Posicao(_Sinal.gear, _Formato.gear, 3, 40, 16, 51),
    _Posicao(_Sinal.speed, _Formato.blade, 78, 8, 20, 46),
    _Posicao(_Sinal.temp, _Formato.iron, 78, 59, 20, 32),
  ],
  EstiloPainel.trilha: [
    _Posicao(_Sinal.speed, _Formato.needle, 1, 7, 33, 83),
    _Posicao(_Sinal.temp, _Formato.small, 36, 7, 15, 51),
    _Posicao(_Sinal.fuel, _Formato.small, 50, 7, 15, 51),
    _Posicao(_Sinal.battery, _Formato.iron, 38, 62, 24, 29),
    _Posicao(_Sinal.rpm, _Formato.needle, 66, 7, 33, 83),
  ],
  EstiloPainel.rx7Fd3s: [
    _Posicao(_Sinal.temp, _Formato.small, 1, 1, 17, 35),
    _Posicao(_Sinal.oil, _Formato.small, 2, 34, 16, 33),
    _Posicao(_Sinal.fuel, _Formato.small, 1, 65, 17, 34),
    _Posicao(_Sinal.rpm, _Formato.needle, 18, 0, 45, 100),
    _Posicao(_Sinal.speed, _Formato.needle, 61, 12, 37, 85),
  ],
  EstiloPainel.supraMk4: [
    _Posicao(_Sinal.speed, _Formato.needle, 2, 14, 32, 77),
    _Posicao(_Sinal.rpm, _Formato.needle, 32, 1, 38, 97),
    _Posicao(_Sinal.fuel, _Formato.small, 70, 12, 25, 45),
    _Posicao(_Sinal.temp, _Formato.small, 72, 53, 23, 43),
  ],
  EstiloPainel.skylineR33: [
    _Posicao(_Sinal.speed, _Formato.needle, 2, 1, 37, 85),
    _Posicao(_Sinal.rpm, _Formato.needle, 37, 1, 38, 86),
    _Posicao(_Sinal.temp, _Formato.small, 76, 5, 22, 40),
    _Posicao(_Sinal.fuel, _Formato.small, 76, 47, 22, 41),
    _Posicao(_Sinal.boost, _Formato.iron, 35, 87, 35, 12),
  ],
};
// FIM COMPOSICOES

class _VisualPainel {
  const _VisualPainel(
    this.fundo,
    this.luz,
    this.acabamento,
    this.fonte,
    this.raio,
    this.aro,
  );

  final int fundo, luz;
  final _Acabamento acabamento;
  final String? fonte;
  final double raio;
  final _Aro aro;

  static _VisualPainel? doEstilo(EstiloPainel estilo) => switch (estilo) {
    EstiloPainel.esportivo => const _VisualPainel(
      0xFF19181B,
      0xFF3A2528,
      _Acabamento.recorte,
      'sans-serif-condensed',
      14,
      _Aro.duplo,
    ),
    EstiloPainel.giroCentral => const _VisualPainel(
      0xFF1C1016,
      0xFF642937,
      _Acabamento.moldura,
      'sans-serif-condensed',
      8,
      _Aro.circular,
    ),
    EstiloPainel.corteAngular => const _VisualPainel(
      0xFF161B12,
      0xFF364B11,
      _Acabamento.canto,
      null,
      8,
      _Aro.facetado,
    ),
    EstiloPainel.precisao => const _VisualPainel(
      0xFF202429,
      0xFF626D75,
      _Acabamento.moldura,
      null,
      24,
      _Aro.duplo,
    ),
    EstiloPainel.faixaTrack => const _VisualPainel(
      0xFF151719,
      0xFF563012,
      _Acabamento.discreto,
      'sans-serif-condensed',
      7,
      _Aro.liso,
    ),
    EstiloPainel.granTurismo => const _VisualPainel(
      0xFF101F19,
      0xFF3B5447,
      _Acabamento.moldura,
      'serif',
      32,
      _Aro.circular,
    ),
    EstiloPainel.curvaSprint => const _VisualPainel(
      0xFF200F12,
      0xFF522327,
      _Acabamento.recorte,
      'sans-serif-condensed',
      13,
      _Aro.liso,
    ),
    EstiloPainel.dadosPista => const _VisualPainel(
      0xFF181B23,
      0xFF4C2735,
      _Acabamento.malha,
      'monospace',
      8,
      _Aro.liso,
    ),
    EstiloPainel.oitenta => const _VisualPainel(
      0xFF101E16,
      0xFF314C25,
      _Acabamento.fosforo,
      'monospace',
      6,
      _Aro.liso,
    ),
    EstiloPainel.muscle => const _VisualPainel(
      0xFF261D1D,
      0xFF543033,
      _Acabamento.moldura,
      'sans-serif-condensed',
      17,
      _Aro.duplo,
    ),
    EstiloPainel.duplaAmbar => const _VisualPainel(
      0xFF191C21,
      0xFF49321E,
      _Acabamento.moldura,
      null,
      18,
      _Aro.circular,
    ),
    EstiloPainel.panoramico => const _VisualPainel(
      0xFF101927,
      0xFF2C405F,
      _Acabamento.recorte,
      null,
      12,
      _Aro.liso,
    ),
    EstiloPainel.linhaPerformance => const _VisualPainel(
      0xFF081B21,
      0xFF205361,
      _Acabamento.canto,
      null,
      12,
      _Aro.facetado,
    ),
    EstiloPainel.etapaRali => const _VisualPainel(
      0xFF22171B,
      0xFF593039,
      _Acabamento.faixa,
      'sans-serif-condensed',
      10,
      _Aro.liso,
    ),
    EstiloPainel.faixaVermelha => const _VisualPainel(
      0xFF211118,
      0xFF5A2331,
      _Acabamento.recorte,
      'monospace',
      10,
      _Aro.liso,
    ),
    EstiloPainel.faixaUrbana => const _VisualPainel(
      0xFF1A2336,
      0xFF334B69,
      _Acabamento.discreto,
      null,
      20,
      _Aro.liso,
    ),
    EstiloPainel.orbital => const _VisualPainel(
      0xFF34271F,
      0xFF633A28,
      _Acabamento.moldura,
      'serif',
      34,
      _Aro.duplo,
    ),
    EstiloPainel.linhaAlta => const _VisualPainel(
      0xFF0B2029,
      0xFF1B505C,
      _Acabamento.faixa,
      null,
      15,
      _Aro.liso,
    ),
    EstiloPainel.urbano => const _VisualPainel(
      0xFF252418,
      0xFF524624,
      _Acabamento.trilha,
      null,
      18,
      _Aro.liso,
    ),
    EstiloPainel.ritmoN => const _VisualPainel(
      0xFF111E32,
      0xFF2E5885,
      _Acabamento.recorte,
      'sans-serif-condensed',
      22,
      _Aro.facetado,
    ),
    EstiloPainel.trilha => const _VisualPainel(
      0xFF272419,
      0xFF4B4229,
      _Acabamento.trilha,
      'monospace',
      8,
      _Aro.circular,
    ),
    EstiloPainel.rx7Fd3s => const _VisualPainel(
      0xFF151311,
      0xFF312720,
      _Acabamento.moldura,
      'sans-serif-condensed',
      22,
      _Aro.liso,
    ),
    EstiloPainel.supraMk4 => const _VisualPainel(
      0xFF15191C,
      0xFF2B343B,
      _Acabamento.moldura,
      null,
      28,
      _Aro.liso,
    ),
    EstiloPainel.skylineR33 => const _VisualPainel(
      0xFF111A20,
      0xFF213339,
      _Acabamento.moldura,
      null,
      12,
      _Aro.circular,
    ),
    _ => null,
  };
}

enum EstiloPainel {
  esportivo(
    'Esportivo',
    _Arranjo.esportivo,
    referencia: 'Mitsubishi Lancer Evolution X',
    destaque: 0xFFFF8265,
  ),
  analogico('Analógico', _Arranjo.analogico),
  digital('Digital', _Arranjo.digital),
  retro('Retrô', _Arranjo.retro),
  giroCentral(
    'Giro Central',
    _Arranjo.giro,
    referencia: 'Ferrari',
    destaque: 0xFFFFCD5B,
  ),
  corteAngular(
    'Corte Angular',
    _Arranjo.pista,
    referencia: 'Lamborghini',
    destaque: 0xFFD3F374,
  ),
  precisao(
    'Precisão',
    _Arranjo.giro,
    referencia: 'Porsche 911',
    destaque: 0xFFF3E6D4,
    espelhado: true,
  ),
  faixaTrack(
    'Faixa Track',
    _Arranjo.alto,
    referencia: 'McLaren',
    destaque: 0xFFFF994A,
  ),
  granTurismo(
    'Gran Turismo',
    _Arranjo.dupla,
    referencia: 'Aston Martin',
    destaque: 0xFFAFE4C2,
  ),
  curvaSprint(
    'Curva Sprint',
    _Arranjo.pista,
    referencia: 'Chevrolet Corvette',
    destaque: 0xFFFF776F,
    espelhado: true,
  ),
  dadosPista(
    'Dados de Pista',
    _Arranjo.viagem,
    referencia: 'Nissan GT-R',
    destaque: 0xFFFFA096,
  ),
  oitenta(
    'Oitenta',
    _Arranjo.retro,
    referencia: 'Ford Mustang',
    destaque: 0xFF93E7AD,
    espelhado: true,
  ),
  muscle(
    'Muscle',
    _Arranjo.analogico,
    referencia: 'Dodge Challenger',
    destaque: 0xFFF17972,
  ),
  duplaAmbar('Dupla Âmbar', _Arranjo.dupla, referencia: 'BMW clássicos'),
  panoramico(
    'Panorâmico',
    _Arranjo.panorama,
    referencia: 'Audi Virtual Cockpit',
  ),
  linhaPerformance(
    'Linha de Performance',
    _Arranjo.pista,
    referencia: 'Mercedes-AMG',
    destaque: 0xFF76DCD8,
  ),
  etapaRali(
    'Etapa de Rali',
    _Arranjo.alto,
    referencia: 'Toyota GR',
    destaque: 0xFFF79A88,
  ),
  faixaVermelha(
    'Faixa Vermelha',
    _Arranjo.pista,
    referencia: 'Honda Type R',
    destaque: 0xFFFF706D,
  ),
  faixaUrbana(
    'Faixa Urbana',
    _Arranjo.panorama,
    referencia: 'Volkswagen Golf GTI',
    destaque: 0xFFC8DCF8,
    espelhado: true,
  ),
  orbital('Orbital', _Arranjo.orbita, referencia: 'Fiat 500'),
  linhaAlta('Linha Alta', _Arranjo.alto, referencia: 'Peugeot i-Cockpit'),
  urbano(
    'Urbano',
    _Arranjo.viagem,
    referencia: 'Renault Kardian',
    destaque: 0xFFFFD87F,
    espelhado: true,
  ),
  ritmoN(
    'Ritmo N',
    _Arranjo.giro,
    referencia: 'Hyundai N',
    destaque: 0xFFA6D9FF,
  ),
  trilha(
    'Trilha',
    _Arranjo.esportivo,
    referencia: 'Jeep Wrangler',
    destaque: 0xFFEFC38C,
    espelhado: true,
  ),
  rx7Fd3s(
    'FD3S',
    _Arranjo.analogico,
    referencia: 'Mazda RX-7 FD3S',
    destaque: 0xFFFF795F,
  ),
  supraMk4(
    'MK4',
    _Arranjo.analogico,
    referencia: 'Toyota Supra MK4',
    destaque: 0xFFFF8E69,
  ),
  skylineR33(
    'R33',
    _Arranjo.analogico,
    referencia: 'Nissan Skyline GT-R R33',
    destaque: 0xFFBDE7E0,
  );

  const EstiloPainel(
    this.rotulo,
    this._arranjo, {
    this.referencia,
    this.destaque,
    this.espelhado = false,
  });
  final String rotulo;
  final _Arranjo _arranjo;
  final String? referencia;
  final int? destaque;
  final bool espelhado;
}

/// Informação que uma peça do painel mostra.
enum SinalPainel {
  velocidade('Velocidade', _Sinal.speed),
  giro('Giro do motor', _Sinal.rpm),
  temperatura('Temperatura', _Sinal.temp),
  combustivel('Combustível', _Sinal.fuel),
  bateria('Bateria', _Sinal.battery),
  oleo('Pressão do óleo', _Sinal.oil),
  turbo('Pressão do turbo', _Sinal.boost),
  marcha('Marcha', _Sinal.gear),
  historico('Histórico de velocidade', _Sinal.history);

  const SinalPainel(this.rotulo, this._interno);
  final String rotulo;
  final _Sinal _interno;

  static SinalPainel _de(_Sinal sinal) =>
      values.firstWhere((s) => s._interno == sinal);
}

const _nomesFormato = {
  _Formato.small: 'Mostrador pequeno',
  _Formato.sun: 'Mostrador amarelo',
  _Formato.needle: 'Mostrador de ponteiro',
  _Formato.ramp: 'Barra em rampa',
  _Formato.blade: 'Bloco digital',
  _Formato.gear: 'Quadro de marcha',
  _Formato.iron: 'Barra fina',
  _Formato.ivory: 'Mostrador marfim',
  _Formato.led: 'Barra de LED',
  _Formato.plain: 'Número digital',
  _Formato.arc: 'Arco digital',
  _Formato.history: 'Gráfico de histórico',
  _Formato.seven: 'Display de sete segmentos',
  _Formato.ring: 'Anel digital',
  _Formato.orbital: 'Arcos concêntricos',
  _Formato.cobalt: 'Mostrador azul',
};

/*
Peça tirada de um estilo: o instrumento nº [indice] da composição de
[origem]. Mantém o formato, a face e as cores do estilo de origem.
*/
class PecaPainel {
  const PecaPainel(this.origem, this.indice, {this.sinal});

  final EstiloPainel origem;
  final int indice;

  /// Sinal escolhido para a peça. Nulo mantém o sinal original.
  final SinalPainel? sinal;

  _Posicao? get _posicao {
    final lista = _composicoes[origem];
    if (lista == null || indice < 0 || indice >= lista.length) return null;
    return lista[indice];
  }

  bool get valida =>
      _posicao != null && (sinal == null || sinaisCompativeis.contains(sinal));

  SinalPainel get sinalOriginal => SinalPainel._de(_posicao!.sinal);
  SinalPainel get sinalAtual => sinal ?? sinalOriginal;

  /// Nome do tipo de peça, como "Mostrador amarelo".
  String get nome => _nomesFormato[_posicao!.formato]!;

  /// Sinais que o formato da peça consegue mostrar.
  List<SinalPainel> get sinaisCompativeis => switch (_posicao?.formato) {
    null => const [],
    _Formato.gear => const [SinalPainel.marcha],
    _Formato.history => const [SinalPainel.historico],
    _ => const [
      SinalPainel.velocidade,
      SinalPainel.giro,
      SinalPainel.temperatura,
      SinalPainel.combustivel,
      SinalPainel.bateria,
      SinalPainel.oleo,
      SinalPainel.turbo,
    ],
  };

  PecaPainel comSinal(SinalPainel? novo) =>
      PecaPainel(origem, indice, sinal: novo == sinalOriginal ? null : novo);

  /// Todas as peças de todos os estilos que têm composição.
  static List<PecaPainel> catalogo() => [
    for (final MapEntry(key: estilo, value: lista) in _composicoes.entries)
      for (var i = 0; i < lista.length; i++) PecaPainel(estilo, i),
  ];

  Map<String, Object?> toJson() => {
    'origem': origem.name,
    'indice': indice,
    if (sinal != null) 'sinal': sinal!.name,
  };

  static PecaPainel? fromJson(Object? json) {
    if (json is! Map) return null;
    final origem = EstiloPainel.values.asNameMap()[json['origem']];
    final indice = json['indice'];
    if (origem == null || indice is! int) return null;
    final peca = PecaPainel(
      origem,
      indice,
      sinal: SinalPainel.values.asNameMap()[json['sinal']],
    );
    return peca.valida ? peca : null;
  }

  @override
  bool operator ==(Object other) =>
      other is PecaPainel &&
      other.origem == origem &&
      other.indice == indice &&
      other.sinal == sinal;

  @override
  int get hashCode => Object.hash(origem, indice, sinal);
}

/*
Painel montado: usa as posições e o acabamento da [base] e troca as peças
dos espaços escolhidos. Espaço sem peça escolhida mantém a original.
*/
class PainelMontado {
  const PainelMontado({
    required this.nome,
    required this.base,
    this.pecas = const [],
  });

  final String nome;
  final EstiloPainel base;
  final List<PecaPainel?> pecas;

  /// Estilos que podem servir de base (os que têm composição).
  static List<EstiloPainel> get basesDisponiveis => [
    for (final estilo in EstiloPainel.values)
      if (_composicoes.containsKey(estilo)) estilo,
  ];

  int get quantidadeEspacos => _composicoes[base]?.length ?? 0;

  /// Peça que ocupa o espaço [i]: a escolhida ou a original da base.
  PecaPainel pecaDoEspaco(int i) =>
      (i < pecas.length ? pecas[i] : null) ?? PecaPainel(base, i);

  PainelMontado comPeca(int i, PecaPainel? peca) {
    final lista = List<PecaPainel?>.generate(
      quantidadeEspacos,
      (k) => k < pecas.length ? pecas[k] : null,
    );
    lista[i] = peca == PecaPainel(base, i) ? null : peca;
    return PainelMontado(nome: nome, base: base, pecas: lista);
  }

  /// Trocar a base recomeça as peças, porque os espaços mudam.
  PainelMontado comBase(EstiloPainel nova) =>
      PainelMontado(nome: nome, base: nova);

  PainelMontado comNome(String novo) =>
      PainelMontado(nome: novo, base: base, pecas: pecas);

  List<_Posicao> get _posicoes {
    final lista = _composicoes[base] ?? const <_Posicao>[];
    return [
      for (var i = 0; i < lista.length; i++)
        if (i < pecas.length &&
            pecas[i] != null &&
            pecas[i]!.valida &&
            pecas[i]!._posicao != null)
          _Posicao(
            pecas[i]!.sinalAtual._interno,
            pecas[i]!._posicao!.formato,
            lista[i].x,
            lista[i].y,
            lista[i].largura,
            lista[i].altura,
            origem: pecas[i]!.origem,
          )
        else
          lista[i],
    ];
  }

  Map<String, Object?> toJson() => {
    'nome': nome,
    'base': base.name,
    'pecas': [for (final peca in pecas) peca?.toJson()],
  };

  static PainelMontado? fromJson(Object? json) {
    if (json is! Map) return null;
    final base = EstiloPainel.values.asNameMap()[json['base']];
    if (base == null || !_composicoes.containsKey(base)) return null;
    final nome = json['nome'];
    final pecas = json['pecas'];
    return PainelMontado(
      nome: nome is String && nome.trim().isNotEmpty ? nome : 'Meu painel',
      base: base,
      pecas: [
        if (pecas is List)
          for (final peca in pecas.take(_composicoes[base]!.length))
            PecaPainel.fromJson(peca),
      ],
    );
  }
}

/*
Prévia de uma peça sozinha, com as cores do estilo de onde ela veio. Usada
no catálogo do montador.
*/
class PreviaPeca extends StatelessWidget {
  const PreviaPeca({super.key, required this.peca, required this.leitura});

  final PecaPainel peca;
  final LeituraPainel leitura;

  @override
  Widget build(BuildContext context) {
    final original = peca._posicao;
    if (original == null) return const SizedBox.shrink();
    final pos = _Posicao(
      peca.sinalAtual._interno,
      original.formato,
      0,
      0,
      100,
      100,
    );
    final paleta = _Paleta.doEstilo(peca.origem);
    final composicao = _ComposicaoInstrumentos(
      posicoes: const [],
      estilo: peca.origem,
      paleta: paleta,
      historico: const [],
      marcha: leitura.marcha,
      dados: _dadosDaLeitura(leitura),
    );
    return ColoredBox(
      color: paleta.fundo,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            composicao._instrumento(pos),
            if (pos.formato == _Formato.arc) composicao._leituraArco(pos),
          ],
        ),
      ),
    );
  }
}

/// Medidas usadas pela prévia de peça, nas mesmas escalas do painel.
Map<_Sinal, _Medida> _dadosDaLeitura(LeituraPainel leitura) => {
  _Sinal.speed: _Medida('VELOCIDADE', 'km/h', leitura.velocidade, 0, 200),
  _Sinal.rpm: _Medida(
    'GIRO DO MOTOR',
    'rpm',
    leitura.rpm,
    0,
    8000,
    alerta: 6500,
  ),
  _Sinal.temp: _Medida(
    'TEMPERATURA',
    '°C',
    leitura.temperatura,
    40,
    120,
    alerta: 105,
  ),
  _Sinal.fuel: _Medida(
    'COMBUSTÍVEL',
    '%',
    leitura.combustivelPercentual,
    0,
    100,
  ),
  _Sinal.battery: _Medida('BATERIA', 'V', leitura.bateria, 10, 16),
  _Sinal.oil: _Medida('PRESSÃO DO ÓLEO', 'bar', leitura.pressaoOleoBar, 0, 8),
  _Sinal.boost: _Medida(
    'PRESSÃO DO TURBO',
    'bar',
    leitura.pressaoTurboBar,
    0,
    1.5,
  ),
};

/// Valores ausentes permanecem nulos e aparecem como traço no painel.
class LeituraPainel {
  const LeituraPainel({
    this.velocidade,
    this.rpm,
    this.temperatura,
    this.bateria,
    this.hodometro,
    this.marcha,
    this.combustivelPercentual,
    this.cargaPercentual,
    this.autonomiaKm,
    this.parcialKm,
    this.consumoMedioKmL,
    this.consumoEletricoKwh100Km,
    this.mensagemPainel,
    this.pressaoOleoBar,
    this.pressaoTurboBar,
    this.indicadores = const {},
  });

  final double? velocidade;
  final double? rpm;
  final double? temperatura;
  final double? bateria;
  final double? hodometro;
  final String? marcha;
  final double? combustivelPercentual, cargaPercentual, autonomiaKm, parcialKm;
  final double? consumoMedioKmL, consumoEletricoKwh100Km;
  final String? mensagemPainel;
  final double? pressaoOleoBar, pressaoTurboBar;

  /// Uma chave ausente representa um estado desconhecido.
  final Map<IndicadorPainel, bool> indicadores;
}

enum IndicadorPainel {
  setaEsquerda(
    'Seta esquerda',
    0xFF7AF7AA,
    '12 6 6 12 12 18 12 15 20 15 20 9 12 9 12 6',
  ),
  luzesPosicao(
    'Luzes de posição',
    0xFF7AF7AA,
    '8 6 5 8 5 16 8 18 8 6|16 6 19 8 19 16 16 18 16 6|1 8 3 9|1 12 3 12|1 16 3 15|21 9 23 8|21 12 23 12|21 15 23 16',
  ),
  farolBaixo(
    'Farol baixo',
    0xFF7AF7AA,
    '15 6 19 7 22 10 22 14 19 17 15 18 13 18 13 6 15 6|3 11 10 8|3 15 10 12|3 19 10 16',
  ),
  farolAlto(
    'Farol alto',
    0xFF87BCFF,
    '15 6 19 7 22 10 22 14 19 17 15 18 13 18 13 6 15 6|2 8 10 8|2 12 10 12|2 16 10 16',
  ),
  sistemaCarga(
    'Sistema de carga',
    0xFFFF7C75,
    '3 7 21 7 21 18 3 18 3 7|6 7 6 5 9 5 9 7|15 7 15 5 18 5 18 7|6 12 10 12|14 12 18 12|16 10 16 14',
  ),
  pressaoOleo(
    'Pressão do óleo',
    0xFFFF7C75,
    '3 9 7 9 9 7 15 7 17 9 21 7 20 11 16 15 8 15 5 13 3 13 3 9|10 5 14 5|12 5 12 7|21 13 20 16 22 16 21 13',
  ),
  sistemaFreio(
    'Sistema de freio',
    0xFFFF7C75,
    '9 6 15 6 18 9 18 15 15 18 9 18 6 15 6 9 9 6|12 9 12 13|12 15 12 15.1|4 7 2 10 2 14 4 17|20 7 22 10 22 14 20 17',
  ),
  airbag(
    'Airbag',
    0xFFFFC35F,
    '5 5 7 4 9 5 9 7 7 8 5 7 5 5|4 10 7 9 10 11 12 15 8 15 5 19|15 8 18 7 21 9 22 12 20 15 17 15 14 13 14 10 15 8',
  ),
  injecao(
    'Injeção eletrônica',
    0xFFFFC35F,
    '3 8 7 8 9 6 15 6 17 8 21 8 21 16 17 16 17 18 9 18 7 16 3 16 3 8|1 10 1 14|11 6 11 4 15 4|9 11 15 11',
  ),
  setaDireita(
    'Seta direita',
    0xFF7AF7AA,
    '12 6 18 12 12 18 12 15 4 15 4 9 12 9 12 6',
  );

  const IndicadorPainel(this.rotulo, this._cor, this._traco);
  final String rotulo;
  final int _cor;
  final String _traco;
}

/// Painel visual independente. A tela hospedeira fornece as leituras ao vivo.
class PainelCustomizado extends StatelessWidget {
  const PainelCustomizado({
    super.key,
    required this.leitura,
    this.estilo = EstiloPainel.esportivo,
    this.velocidadeMaxima = 200,
    this.rpmMaximo = 8000,
    this.faixaVermelha = 6500,
    this.historicoVelocidade = const [],
    this.montagem,
    this.destaqueEspaco,
  }) : assert(velocidadeMaxima > 0),
       assert(rpmMaximo > 0),
       assert(faixaVermelha > 0 && faixaVermelha < rpmMaximo);

  final LeituraPainel leitura;
  final EstiloPainel estilo;
  final double velocidadeMaxima;
  final double rpmMaximo;
  final double faixaVermelha;
  final List<double?> historicoVelocidade;

  /// Painel montado. Quando vem, a base e as peças dele substituem o estilo.
  final PainelMontado? montagem;

  /// Espaço com contorno de destaque, para o montador mostrar o que é editado.
  final int? destaqueEspaco;

  /// Cor de fundo do estilo, para a tela em volta do painel combinar com ele.
  static Color corDeFundo(EstiloPainel estilo) =>
      _Paleta.doEstilo(estilo).fundo;

  /// Cores e fonte do estilo, para os cartões da Telemetria Simples.
  static TemaPainel tema(EstiloPainel estilo) {
    final p = _Paleta.doEstilo(estilo);
    return TemaPainel(
      fundo: p.fundo,
      superficie: p.mostrador,
      borda: p.linha,
      texto: p.texto,
      suave: p.suave,
      destaque: p.destaque,
      fonte: p.visual?.fonte,
    );
  }

  @override
  Widget build(BuildContext context) {
    final estilo = montagem?.base ?? this.estilo;
    final velocidade = _Medida(
      'VELOCIDADE',
      'km/h',
      leitura.velocidade,
      0,
      velocidadeMaxima,
    );
    final giro = _Medida(
      'GIRO DO MOTOR',
      'rpm',
      leitura.rpm,
      0,
      rpmMaximo,
      alerta: faixaVermelha,
    );
    final temperatura = _Medida(
      'TEMPERATURA',
      '°C',
      leitura.temperatura,
      40,
      120,
      alerta: 105,
    );
    final paleta = _Paleta.doEstilo(estilo);
    final visual = paleta.visual;
    return Semantics(
      container: true,
      label: 'Painel ${estilo.rotulo}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: visual == null ? paleta.fundo : null,
          gradient: visual == null
              ? null
              : RadialGradient(
                  center: const Alignment(.1, -1.45),
                  radius: 1.26,
                  colors: [Color(visual.luz), paleta.fundo],
                ),
          borderRadius: BorderRadius.circular(visual?.raio ?? 24),
          border: Border.all(color: paleta.linha),
        ),
        child: CustomPaint(
          painter: visual == null ? null : _Guarnicao(visual, paleta),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, box) {
                final compacto = box.maxWidth < 560;
                Widget medidor(
                  _Medida dado, {
                  bool barra = false,
                  _Medida? secundario,
                }) => _Medidor(
                  dado: dado,
                  paleta: paleta,
                  estilo: estilo,
                  barra: barra,
                  secundario: secundario,
                );
                final barraGiro = medidor(giro, barra: true);
                final barraTemp = medidor(temperatura, barra: true);
                final arranjo = estilo._arranjo;
                final instrumentos = switch (arranjo) {
                  _Arranjo.esportivo => [
                    _Medidor(dado: velocidade, paleta: paleta, estilo: estilo),
                    _Pilha(
                      children: [
                        _Medidor(
                          dado: giro,
                          paleta: paleta,
                          estilo: estilo,
                          barra: true,
                        ),
                        _Medidor(
                          dado: temperatura,
                          paleta: paleta,
                          estilo: estilo,
                          barra: true,
                        ),
                      ],
                    ),
                  ],
                  _Arranjo.analogico => [
                    _Medidor(dado: giro, paleta: paleta, estilo: estilo),
                    _Medidor(dado: velocidade, paleta: paleta, estilo: estilo),
                    _Medidor(dado: temperatura, paleta: paleta, estilo: estilo),
                  ],
                  _Arranjo.digital => [
                    _Pilha(
                      children: [
                        _Medidor(
                          dado: giro,
                          paleta: paleta,
                          estilo: estilo,
                          barra: true,
                        ),
                        _Medidor(
                          dado: temperatura,
                          paleta: paleta,
                          estilo: estilo,
                          barra: true,
                        ),
                      ],
                    ),
                    _VelocidadeDigital(dado: velocidade, paleta: paleta),
                  ],
                  _Arranjo.retro => [
                    _VelocidadeDigital(
                      dado: velocidade,
                      paleta: paleta,
                      retro: true,
                      seteSegmentos: estilo == EstiloPainel.oitenta,
                    ),
                    _Pilha(
                      children: [
                        _Medidor(
                          dado: giro,
                          paleta: paleta,
                          estilo: estilo,
                          barra: true,
                        ),
                        _Medidor(
                          dado: temperatura,
                          paleta: paleta,
                          estilo: estilo,
                          barra: true,
                        ),
                      ],
                    ),
                  ],
                  _Arranjo.dupla =>
                    compacto
                        ? [
                            _Faixa(
                              children: [medidor(velocidade), medidor(giro)],
                            ),
                            barraTemp,
                          ]
                        : [medidor(velocidade), barraTemp, medidor(giro)],
                  _Arranjo.panorama => [
                    _VelocidadeDigital(dado: velocidade, paleta: paleta),
                    _Pilha(
                      children: [
                        _Historico(
                          valores: historicoVelocidade,
                          paleta: paleta,
                          maximo: velocidadeMaxima,
                        ),
                        _Faixa(children: [barraGiro, barraTemp]),
                      ],
                    ),
                  ],
                  _Arranjo.alto => [
                    _VelocidadeDigital(
                      dado: velocidade,
                      paleta: paleta,
                      altura: 128,
                    ),
                    _Faixa(children: [barraGiro, barraTemp]),
                  ],
                  _Arranjo.orbita => [
                    medidor(velocidade, secundario: giro),
                    barraTemp,
                  ],
                  _Arranjo.pista => [
                    barraGiro,
                    _Faixa(
                      children: estilo.espelhado
                          ? [
                              barraTemp,
                              _VelocidadeDigital(
                                dado: velocidade,
                                paleta: paleta,
                                altura: 128,
                              ),
                            ]
                          : [
                              _VelocidadeDigital(
                                dado: velocidade,
                                paleta: paleta,
                                altura: 128,
                              ),
                              barraTemp,
                            ],
                    ),
                  ],
                  _Arranjo.giro => [
                    medidor(giro),
                    _Pilha(
                      children: [
                        _VelocidadeDigital(
                          dado: velocidade,
                          paleta: paleta,
                          altura: 128,
                        ),
                        barraTemp,
                      ],
                    ),
                  ],
                  _Arranjo.viagem => [
                    _Pilha(
                      children: [
                        _VelocidadeDigital(
                          dado: velocidade,
                          paleta: paleta,
                          altura: 128,
                        ),
                        barraGiro,
                      ],
                    ),
                    _Pilha(
                      children: [
                        _Historico(
                          valores: historicoVelocidade,
                          paleta: paleta,
                          maximo: velocidadeMaxima,
                        ),
                        barraTemp,
                      ],
                    ),
                  ],
                };
                final pilha =
                    arranjo == _Arranjo.alto || arranjo == _Arranjo.pista;
                final ordenados = estilo.espelhado && !pilha
                    ? instrumentos.reversed.toList()
                    : instrumentos;
                final rodape = [
                  _info('BATERIA', _texto(leitura.bateria, 1, ' V'), paleta),
                  _info(
                    'HODÔMETRO',
                    _texto(leitura.hodometro, 0, ' km'),
                    paleta,
                  ),
                  _info(
                    'MARCHA',
                    leitura.marcha?.trim().isNotEmpty == true
                        ? leitura.marcha!.trim()
                        : '–',
                    paleta,
                  ),
                ];
                final niveis = [
                  _NivelPainel(
                    'COMBUSTÍVEL',
                    leitura.combustivelPercentual,
                    paleta,
                  ),
                  if (leitura.cargaPercentual case final valor?
                      when valor.isFinite)
                    _NivelPainel('CARGA', valor, paleta),
                ];
                final computador = [
                  _info('PARCIAL', _texto(leitura.parcialKm, 1, ' km'), paleta),
                  _info(
                    'CONSUMO MÉDIO',
                    _texto(leitura.consumoMedioKmL, 1, ' km/L'),
                    paleta,
                  ),
                  if (leitura.consumoEletricoKwh100Km case final valor?
                      when valor.isFinite)
                    _info(
                      'CONSUMO ELÉTRICO',
                      _texto(valor, 1, ' kWh/100 km'),
                      paleta,
                    ),
                  _info(
                    'AUTONOMIA',
                    _texto(leitura.autonomiaKm, 0, ' km'),
                    paleta,
                  ),
                ];
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      montagem?.nome ?? estilo.rotulo,
                      style: TextStyle(
                        color: paleta.texto,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _LuzesPainel(estados: leitura.indicadores, paleta: paleta),
                    const SizedBox(height: 10),
                    if ((montagem?._posicoes ?? _composicoes[estilo])
                        case final composicao?)
                      _ComposicaoInstrumentos(
                        posicoes: composicao,
                        destaque: destaqueEspaco,
                        paleta: paleta,
                        estilo: estilo,
                        marcha: leitura.marcha,
                        historico: historicoVelocidade,
                        dados: {
                          _Sinal.speed: velocidade,
                          _Sinal.rpm: giro,
                          _Sinal.temp: temperatura,
                          _Sinal.fuel: _Medida(
                            'COMBUSTÍVEL',
                            '%',
                            leitura.combustivelPercentual,
                            0,
                            100,
                          ),
                          _Sinal.battery: _Medida(
                            'BATERIA',
                            'V',
                            leitura.bateria,
                            10,
                            16,
                          ),
                          _Sinal.oil: _Medida(
                            'PRESSÃO DO ÓLEO',
                            'bar',
                            leitura.pressaoOleoBar,
                            0,
                            8,
                          ),
                          _Sinal.boost: _Medida(
                            'PRESSÃO DO TURBO',
                            'bar',
                            leitura.pressaoTurboBar,
                            0,
                            1.5,
                          ),
                        },
                      )
                    else if (compacto && arranjo == _Arranjo.analogico)
                      _Pilha(
                        children: [
                          instrumentos[1],
                          Row(
                            children: [
                              Expanded(child: instrumentos[0]),
                              const SizedBox(width: 8),
                              Expanded(child: instrumentos[2]),
                            ],
                          ),
                        ],
                      )
                    else if (compacto || pilha)
                      _Pilha(children: ordenados)
                    else
                      _Faixa(children: ordenados),
                    const SizedBox(height: 12),
                    if (niveis.isNotEmpty || computador.isNotEmpty) ...[
                      Wrap(
                        spacing: 20,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [...niveis, ...computador],
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (leitura.mensagemPainel case final mensagem?
                        when mensagem.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          mensagem,
                          style: TextStyle(color: paleta.texto),
                        ),
                      ),
                    Wrap(spacing: 24, runSpacing: 12, children: rodape),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Guarnicao extends CustomPainter {
  const _Guarnicao(this.visual, this.paleta);
  final _VisualPainel visual;
  final _Paleta paleta;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 54) return;
    final tinta = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final area = (Offset.zero & size).deflate(6);
    final moldura = RRect.fromRectAndRadius(
      area,
      Radius.circular(visual.raio * .8),
    );
    canvas.save();
    canvas.clipRRect(moldura);
    switch (visual.acabamento) {
      case _Acabamento.moldura:
        canvas.drawRRect(moldura, tinta..color = paleta.suave.withAlpha(110));
      case _Acabamento.canto:
        final raio = math.min(size.shortestSide * .13, 42.0);
        for (final lado in [area.left, area.right]) {
          final direcao = lado == area.left ? 1 : -1;
          final canto = Path()
            ..moveTo(lado, area.top + raio)
            ..lineTo(lado + direcao * raio, area.top)
            ..lineTo(lado + direcao * raio * 2, area.top);
          canvas.drawPath(canto, tinta..color = paleta.destaque.withAlpha(185));
        }
      case _Acabamento.malha || _Acabamento.fosforo:
        final passo = visual.acabamento == _Acabamento.fosforo ? 5.0 : 42.0;
        tinta.color = paleta.suave.withAlpha(
          visual.acabamento == _Acabamento.fosforo ? 12 : 27,
        );
        for (var y = area.top; y < area.bottom; y += passo) {
          canvas.drawLine(Offset(area.left, y), Offset(area.right, y), tinta);
        }
        if (visual.acabamento == _Acabamento.malha) {
          for (var x = area.left; x < area.right; x += passo) {
            canvas.drawLine(Offset(x, area.top), Offset(x, area.bottom), tinta);
          }
        }
      case _Acabamento.faixa ||
          _Acabamento.discreto ||
          _Acabamento.recorte ||
          _Acabamento.trilha:
        final fracao = switch (visual.acabamento) {
          _Acabamento.faixa => .9,
          _Acabamento.discreto => .19,
          _Acabamento.recorte => .45,
          _ => .27,
        };
        final linha = Path()
          ..moveTo(area.left, area.top)
          ..lineTo(area.left + area.width * fracao, area.top);
        if (visual.acabamento == _Acabamento.trilha) {
          linha.relativeLineTo(14, 8);
          linha.relativeLineTo(18, 0);
        }
        canvas.drawPath(
          linha,
          tinta
            ..strokeWidth = 3
            ..color = paleta.destaque.withAlpha(180),
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Guarnicao oldDelegate) =>
      oldDelegate.visual != visual || oldDelegate.paleta != paleta;
}

class _ComposicaoInstrumentos extends StatelessWidget {
  const _ComposicaoInstrumentos({
    required this.posicoes,
    required this.dados,
    required this.estilo,
    required this.paleta,
    required this.historico,
    this.marcha,
    this.destaque,
  });
  final int? destaque;
  final List<_Posicao> posicoes;
  final Map<_Sinal, _Medida> dados;
  final EstiloPainel estilo;
  final _Paleta paleta;
  final List<double?> historico;
  final String? marcha;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caixa) {
      final largura = caixa.maxWidth;
      final proporcao = largura < 600
          ? 2.15
          : estilo == EstiloPainel.faixaTrack
          ? 4.25
          : 3.1;
      final altura = (largura / proporcao).clamp(185.0, 370.0);
      return SizedBox(
        height: altura,
        width: largura,
        child: Stack(
          children: [
            for (final pos in _emCamadas(posicoes))
              Positioned(
                left: largura * pos.x / 100,
                top: altura * pos.y / 100,
                width: largura * pos.largura / 100,
                height: altura * pos.altura / 100,
                child: _daOrigem(pos)._instrumento(pos),
              ),
            // Leituras dos arcos por cima dos outros instrumentos, como na prévia.
            for (final pos in posicoes)
              if (pos.formato == _Formato.arc)
                Positioned(
                  left: largura * pos.x / 100,
                  top: altura * pos.y / 100,
                  width: largura * pos.largura / 100,
                  height: altura * pos.altura / 100,
                  child: IgnorePointer(child: _daOrigem(pos)._leituraArco(pos)),
                ),
            if (destaque case final i? when i >= 0 && i < posicoes.length)
              Positioned(
                left: largura * posicoes[i].x / 100,
                top: altura * posicoes[i].y / 100,
                width: largura * posicoes[i].largura / 100,
                height: altura * posicoes[i].altura / 100,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: paleta.destaque, width: 2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _instrumento(_Posicao pos) {
    if (pos.sinal == _Sinal.history) {
      return _bloco(
        _InstrumentoDigital(
          paleta: paleta,
          bloco: true,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'HISTÓRICO DE VELOCIDADE',
                  style: TextStyle(color: paleta.suave, fontSize: 11),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: historico.length < 2
                    ? Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Aguardando leituras',
                            style: TextStyle(color: paleta.suave),
                          ),
                        ),
                      )
                    : CustomPaint(
                        painter: _Trajetoria(
                          historico,
                          paleta,
                          dados[_Sinal.speed]!.max,
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
    }
    if (pos.sinal == _Sinal.gear) {
      return _bloco(
        _InstrumentoDigital(
          paleta: paleta,
          bloco: true,
          child: _ValorInstrumento(
            valor: marcha?.trim().isNotEmpty == true ? marcha! : '–',
            unidade: 'MARCHA',
            paleta: paleta,
            destaque: true,
          ),
        ),
      );
    }
    final dado = dados[pos.sinal]!;
    final texto = _texto(
      dado.valor,
      dado.unidade == 'V' || dado.unidade == 'bar' ? 1 : 0,
    );
    return switch (pos.formato) {
      _Formato.needle ||
      _Formato.small ||
      _Formato.sun ||
      _Formato.ivory ||
      _Formato.cobalt ||
      _Formato.ring ||
      _Formato.orbital => _Medidor(
        dado: dado,
        paleta: paleta,
        estilo: estilo,
        formato: pos.formato,
        secundario: pos.formato == _Formato.orbital ? dados[_Sinal.rpm] : null,
      ),
      _Formato.iron || _Formato.led || _Formato.ramp => LayoutBuilder(
        builder: (context, caixa) {
          final compacto = caixa.maxHeight < 28;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!compacto)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${dado.nome}  $texto ${dado.unidade}',
                    style: TextStyle(color: paleta.suave, fontSize: 12),
                  ),
                ),
              if (!compacto) const SizedBox(height: 4),
              Expanded(
                child: Semantics(
                  label: '${dado.nome} $texto ${dado.unidade}',
                  child: CustomPaint(
                    painter: _ReguaInstrumento(dado, paleta, pos.formato),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      _Formato.arc => CustomPaint(painter: _ArcoInstrumento(dado, paleta)),
      _Formato.seven || _Formato.blade || _Formato.plain => _bloco(
        _InstrumentoDigital(
          paleta: paleta,
          bloco: pos.formato != _Formato.plain,
          child:
              pos.formato == _Formato.seven &&
                  dado.disponivel &&
                  dado.valor! >= 0
              ? Semantics(
                  label: '$texto ${dado.unidade}',
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: 144,
                      height: 75,
                      child: CustomPaint(
                        painter: _SeteSegmentos(
                          dado.valor!.round().toString(),
                          paleta,
                        ),
                      ),
                    ),
                  ),
                )
              : _ValorInstrumento(
                  valor: texto,
                  unidade: dado.unidade,
                  paleta: paleta,
                ),
        ),
      ),
      _Formato.gear || _Formato.history => const SizedBox.shrink(),
    };
  }

  /// Blocos digitais ocupam 88% da altura do espaço, centralizados.
  Widget _bloco(Widget filho) =>
      FractionallySizedBox(heightFactor: .88, child: filho);

  /*
  Entre os mostradores redondos, o maior fica por cima do menor. Os
  mostradores trocam de lugar só entre si; barras, arcos e blocos
  continuam na ordem do layout.
  */
  static List<_Posicao> _emCamadas(List<_Posicao> posicoes) {
    const mostradores = {
      _Formato.needle,
      _Formato.small,
      _Formato.sun,
      _Formato.ivory,
      _Formato.cobalt,
      _Formato.ring,
      _Formato.orbital,
    };
    final lugares = [
      for (var i = 0; i < posicoes.length; i++)
        if (mostradores.contains(posicoes[i].formato)) i,
    ];
    final porTamanho = [for (final i in lugares) posicoes[i]]
      ..sort((a, b) => (a.largura * a.altura).compareTo(b.largura * b.altura));
    final resultado = [...posicoes];
    for (var k = 0; k < lugares.length; k++) {
      resultado[lugares[k]] = porTamanho[k];
    }
    return resultado;
  }

  /// Peça trocada no montador é desenhada com as cores e o estilo de origem.
  _ComposicaoInstrumentos _daOrigem(_Posicao pos) {
    final origem = pos.origem;
    if (origem == null || origem == estilo) return this;
    return _ComposicaoInstrumentos(
      posicoes: const [],
      dados: dados,
      estilo: origem,
      paleta: _Paleta.doEstilo(origem),
      historico: historico,
      marcha: marcha,
    );
  }

  Widget _leituraArco(_Posicao pos) {
    final dado = dados[pos.sinal]!;
    final texto = _texto(
      dado.valor,
      dado.unidade == 'V' || dado.unidade == 'bar' ? 1 : 0,
    );
    return LayoutBuilder(
      builder: (context, caixa) {
        /*
        Mesma regra da prévia: leitura ancorada embaixo, com folga de 5%
        da largura, e número com altura min(21% da largura, 41% da altura).
        */
        final largura = caixa.maxWidth, altura = caixa.maxHeight;
        final numero = math.min(.21 * largura, .41 * altura);
        final bloco = math.min(numero * 79 / 64, altura);
        final folga = math.max(0.0, math.min(.05 * largura, altura - bloco));
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: largura * .14,
              right: largura * .14,
              bottom: folga,
              height: bloco,
              child: _ValorInstrumento(
                valor: texto,
                unidade: dado.unidade,
                paleta: paleta,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _InstrumentoDigital extends StatelessWidget {
  const _InstrumentoDigital({
    required this.paleta,
    required this.bloco,
    required this.child,
  });
  final _Paleta paleta;
  final bool bloco;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(3),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: bloco ? paleta.mostrador : null,
        border: bloco ? Border.all(color: paleta.linha) : null,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Padding(padding: const EdgeInsets.all(6), child: child),
    ),
  );
}

class _ValorInstrumento extends StatelessWidget {
  const _ValorInstrumento({
    required this.valor,
    required this.unidade,
    required this.paleta,
    this.destaque = false,
  });
  final String valor, unidade;
  final _Paleta paleta;
  final bool destaque;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.contain,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          valor,
          style: TextStyle(
            color: destaque ? paleta.destaque : paleta.texto,
            fontFamily: paleta.visual?.fonte,
            fontSize: 64,
            height: 1,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(unidade, style: TextStyle(color: paleta.suave, fontSize: 13)),
      ],
    ),
  );
}

class _ReguaInstrumento extends CustomPainter {
  const _ReguaInstrumento(this.dado, this.paleta, this.formato);
  final _Medida dado;
  final _Paleta paleta;
  final _Formato formato;

  @override
  void paint(Canvas canvas, Size size) {
    final quantidade = formato == _Formato.iron
        ? 9
        : formato == _Formato.ramp
        ? 19
        : 16;
    final largura = size.width / quantidade;
    final altura = math.min(
      size.height,
      formato == _Formato.ramp
          ? 72.0
          : formato == _Formato.led
          ? 20.0
          : 8.0,
    );
    final tinta = Paint();
    for (var i = 0; i < quantidade; i++) {
      final x = i * largura;
      final topo = formato == _Formato.ramp
          ? altura * .62 * (1 - i / (quantidade - 1))
          : 0.0;
      final aceso = (i + .5) / quantidade <= dado.progresso;
      final alerta =
          dado.alerta != null && i / quantidade >= dado.proporcao(dado.alerta!);
      tinta.color = alerta
          ? (aceso ? _corAlerta : _corAlerta.withAlpha(100))
          : aceso
          ? paleta.destaque
          : paleta.linha;
      final rect = Rect.fromLTRB(x, topo, x + largura * .83, altura);
      if (formato == _Formato.ramp) {
        final path = Path()
          ..moveTo(rect.left + largura * .13, rect.top)
          ..lineTo(rect.right, rect.top)
          ..lineTo(rect.right - largura * .13, rect.bottom)
          ..lineTo(rect.left, rect.bottom)
          ..close();
        canvas.drawPath(path, tinta);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(2)),
          tinta,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ReguaInstrumento oldDelegate) => true;
}

class _ArcoInstrumento extends CustomPainter {
  const _ArcoInstrumento(this.dado, this.paleta);
  final _Medida dado;
  final _Paleta paleta;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width * .5, size.height * .67);
    final raioX = size.width * .45, raioY = size.height * .49;
    final oval = Rect.fromCenter(
      center: centro,
      width: raioX * 2,
      height: raioY * 2,
    );
    const inicio = math.pi * .91, volta = math.pi * 1.18;
    final tinta = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      oval,
      inicio,
      volta,
      false,
      tinta
        ..color = paleta.linha
        ..strokeWidth = 5,
    );
    if (dado.progresso > 0)
      canvas.drawArc(
        oval,
        inicio,
        volta * dado.progresso,
        false,
        tinta
          ..color = paleta.destaque
          ..strokeWidth = 4,
      );
    if (dado.alerta case final limite?) {
      final proporcao = dado.proporcao(limite);
      canvas.drawArc(
        oval,
        inicio + volta * proporcao,
        volta * (1 - proporcao),
        false,
        tinta
          ..color = _corAlerta
          ..strokeWidth = 2,
      );
    }
    for (var i = 0; i <= 16; i++) {
      final angulo = inicio + volta * i / 16;
      final vetor = Offset(math.cos(angulo) * raioX, math.sin(angulo) * raioY);
      final maior = i % 4 == 0;
      canvas.drawLine(
        centro + vetor * .91,
        centro + vetor * (maior ? .79 : .855),
        tinta
          ..color = paleta.suave
          ..strokeWidth = maior ? 1.5 : 1,
      );
      if (maior) {
        final divisor = dado.unidade == 'rpm' ? 1000 : 1;
        final n = ((dado.min + (dado.max - dado.min) * i / 16) / divisor)
            .round();
        final rotulo = TextPainter(
          text: TextSpan(
            text: '$n',
            style: TextStyle(
              color: paleta.suave,
              fontSize: (size.height * .085).clamp(7, 15),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        rotulo.paint(
          canvas,
          centro + vetor * .65 - Offset(rotulo.width / 2, rotulo.height / 2),
        );
        rotulo.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ArcoInstrumento oldDelegate) => true;
}

String _texto(double? dado, [int casas = 0, String unidade = '']) =>
    dado == null || !dado.isFinite
    ? '–'
    : '${dado.toStringAsFixed(casas).replaceAll('.', ',')}$unidade';

Widget _info(String nome, String valor, _Paleta paleta) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      nome,
      style: TextStyle(color: paleta.suave, fontSize: 11, letterSpacing: 1),
    ),
    Text(
      valor,
      style: TextStyle(
        color: paleta.texto,
        fontSize: 21,
        fontWeight: FontWeight.w700,
      ),
    ),
  ],
);

class _Pilha extends StatelessWidget {
  const _Pilha({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final item in children)
        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: item),
    ],
  );
}

class _NivelPainel extends StatelessWidget {
  const _NivelPainel(this.rotulo, this.valor, this.paleta);
  final String rotulo;
  final double? valor;
  final _Paleta paleta;

  @override
  Widget build(BuildContext context) {
    final dado = valor;
    final disponivel = dado != null && dado.isFinite;
    final nivel = disponivel ? dado.clamp(0.0, 100.0) : 0.0;
    return SizedBox(
      width: 174,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _info(rotulo, disponivel ? '${nivel.round()}%' : '–', paleta),
          const SizedBox(height: 5),
          Row(
            children: [
              for (var i = 0; i < 10; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 3),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: disponivel && nivel > i * 10
                            ? paleta.destaque
                            : paleta.linha,
                        borderRadius: BorderRadius.circular(1),
                      ),
                      child: const SizedBox(height: 7),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LuzesPainel extends StatelessWidget {
  const _LuzesPainel({required this.estados, required this.paleta});
  final Map<IndicadorPainel, bool> estados;
  final _Paleta paleta;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: paleta.mostrador,
      border: Border.all(color: paleta.linha),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
      // Sem nenhum estado conhecido a faixa fica vazia, mas com a mesma altura.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 25),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 5,
          children: [
            for (final indicador in IndicadorPainel.values)
              if (estados[indicador] case final acesa?)
                Semantics(
                  label: '${indicador.rotulo}: ${acesa ? 'acesa' : 'apagada'}',
                  child: CustomPaint(
                    size: const Size(27, 25),
                    painter: _LuzPintada(
                      indicador,
                      acesa
                          ? Color(indicador._cor)
                          : paleta.suave.withAlpha(78),
                    ),
                  ),
                ),
          ],
        ),
      ),
    ),
  );
}

class _LuzPintada extends CustomPainter {
  const _LuzPintada(this.indicador, this.cor);
  final IndicadorPainel indicador;
  final Color cor;

  static final _formas = {
    for (final item in IndicadorPainel.values)
      item: item._traco.split('|').map((linha) {
        final coords = linha.split(' ').map(double.parse).toList();
        final path = Path()..moveTo(coords[0], coords[1]);
        for (var i = 2; i < coords.length; i += 2) {
          path.lineTo(coords[i], coords[i + 1]);
        }
        return path;
      }).toList(),
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final tinta = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final path in _formas[indicador]!) canvas.drawPath(path, tinta);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LuzPintada oldDelegate) =>
      oldDelegate.indicador != indicador || oldDelegate.cor != cor;
}

class _Faixa extends StatelessWidget {
  const _Faixa({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final child in children)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: child,
          ),
        ),
    ],
  );
}

class _Historico extends StatelessWidget {
  const _Historico({
    required this.valores,
    required this.paleta,
    required this.maximo,
  });
  final List<double?> valores;
  final _Paleta paleta;
  final double maximo;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: paleta.mostrador,
      border: Border.all(color: paleta.linha),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'HISTÓRICO DE VELOCIDADE',
          style: TextStyle(color: paleta.suave, fontSize: 11, letterSpacing: 1),
        ),
        const SizedBox(height: 8),
        if (valores.length < 2)
          SizedBox(
            height: 66,
            child: Center(
              child: Text(
                'Aguardando leituras',
                style: TextStyle(color: paleta.suave),
              ),
            ),
          )
        else
          CustomPaint(
            size: const Size(0, 66),
            painter: _Trajetoria(valores, paleta, maximo),
          ),
      ],
    ),
  );
}

class _Trajetoria extends CustomPainter {
  const _Trajetoria(this.valores, this.paleta, this.maximo);
  final List<double?> valores;
  final _Paleta paleta;
  final double maximo;

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()..color = paleta.linha;
    for (final guia in [.15, .5, .85]) {
      final y = size.height * guia;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), tinta);
    }
    final primeiro = math.max(0, valores.length - 90);
    final divisor = valores.length - primeiro - 1;
    final caminho = Path();
    var continuidade = false;
    for (var i = primeiro; i < valores.length; i++) {
      final valor = valores[i];
      if (valor == null || !valor.isFinite) {
        continuidade = false;
        continue;
      }
      final x = size.width * (i - primeiro) / divisor;
      final y = size.height * (1 - (valor / maximo).clamp(0, 1));
      if (continuidade) {
        caminho.lineTo(x, y);
      } else {
        caminho.moveTo(x, y);
      }
      continuidade = true;
    }
    canvas.drawPath(
      caminho,
      tinta
        ..color = paleta.destaque
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _Trajetoria oldDelegate) => true;
}

class _VelocidadeDigital extends StatelessWidget {
  const _VelocidadeDigital({
    required this.dado,
    required this.paleta,
    this.retro = false,
    this.altura = 172,
    this.seteSegmentos = false,
  });
  final _Medida dado;
  final _Paleta paleta;
  final bool retro;
  final double altura;
  final bool seteSegmentos;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: altura),
    alignment: Alignment.center,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: paleta.mostrador,
      borderRadius: BorderRadius.circular(retro ? 6 : 20),
      border: Border.all(color: paleta.linha),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          dado.nome,
          style: TextStyle(color: paleta.suave, letterSpacing: 2),
        ),
        if (seteSegmentos && dado.disponivel && dado.valor! >= 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Semantics(
                label: _texto(dado.valor),
                child: CustomPaint(
                  size: const Size(144, 68),
                  painter: _SeteSegmentos(
                    dado.valor!.round().toString(),
                    paleta,
                  ),
                ),
              ),
            ),
          )
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _texto(dado.valor),
              style: TextStyle(
                color: paleta.texto,
                fontSize: 88,
                height: 1.1,
                fontFamily:
                    paleta.visual?.fonte ?? (retro ? 'monospace' : null),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        Text(
          dado.unidade,
          style: TextStyle(color: paleta.destaque, fontSize: 16),
        ),
      ],
    ),
  );
}

class _SeteSegmentos extends CustomPainter {
  const _SeteSegmentos(this.valor, this.paleta);
  final String valor;
  final _Paleta paleta;
  static const _digitos = [
    'abcdef',
    'bc',
    'abdeg',
    'abcdg',
    'bcfg',
    'acdfg',
    'acdefg',
    'abc',
    'abcdefg',
    'abcdfg',
  ];
  static const _posicoes = [
    (Offset(11, 5), Offset(40, 5)),
    (Offset(44, 10), Offset(44, 29)),
    (Offset(44, 39), Offset(44, 59)),
    (Offset(11, 64), Offset(40, 64)),
    (Offset(7, 39), Offset(7, 59)),
    (Offset(7, 10), Offset(7, 29)),
    (Offset(11, 34), Offset(40, 34)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final largura = valor.length * 56.0;
    final zoom = math.min(size.width / largura, size.height / 70);
    canvas.save();
    canvas.translate(
      (size.width - largura * zoom) / 2,
      (size.height - 70 * zoom) / 2,
    );
    canvas.scale(zoom);
    final tinta = Paint()
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;
    for (final n in valor.codeUnits) {
      final digito = _digitos[n - 48];
      for (var i = 0; i < _posicoes.length; i++) {
        final (inicio, fim) = _posicoes[i];
        final aceso = digito.contains('abcdefg'[i]);
        canvas.drawLine(
          inicio,
          fim,
          tinta..color = aceso ? paleta.destaque : paleta.linha,
        );
      }
      canvas.translate(56, 0);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SeteSegmentos oldDelegate) =>
      oldDelegate.valor != valor || oldDelegate.paleta != paleta;
}

class _Medidor extends StatelessWidget {
  const _Medidor({
    required this.dado,
    required this.paleta,
    required this.estilo,
    this.barra = false,
    this.secundario,
    this.formato,
  });
  final _Medida dado;
  final _Paleta paleta;
  final EstiloPainel estilo;
  final bool barra;
  final _Medida? secundario;
  final _Formato? formato;

  @override
  Widget build(BuildContext context) {
    final arranjo = estilo._arranjo;
    final analogico = formato != null
        ? formato != _Formato.orbital && formato != _Formato.ring
        : arranjo == _Arranjo.analogico ||
              arranjo == _Arranjo.dupla ||
              arranjo == _Arranjo.giro;
    final face = _FaceMostrador.para(formato);
    final segmento =
        arranjo == _Arranjo.esportivo ||
        arranjo == _Arranjo.retro ||
        arranjo == _Arranjo.pista;
    final leitura =
        '${dado.nome}  ${_texto(dado.valor, 0, ' ${dado.unidade}')}';
    if (barra) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              leitura,
              style: TextStyle(
                color: paleta.texto,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: CustomPaint(
                size: Size(0, estilo == EstiloPainel.corteAngular ? 18 : 13),
                painter: _Barra(
                  dado,
                  paleta,
                  segmento,
                  angular: estilo == EstiloPainel.corteAngular,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${dado.min.toInt()}',
                  style: TextStyle(color: paleta.suave),
                ),
                Text(
                  '${dado.max.toInt()}',
                  style: TextStyle(color: paleta.suave),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: formato == null ? 240 : double.infinity,
        ),
        child: AspectRatio(
          aspectRatio: 1,
          child: Semantics(
            label: secundario == null
                ? leitura
                : '$leitura, ${_texto(secundario!.valor)} rpm',
            excludeSemantics: true,
            child: CustomPaint(
              painter: _Circulo(dado, paleta, analogico, secundario, face),
              child: LayoutBuilder(
                builder: (context, caixa) {
                  /*
                  Nas composições o número acompanha o tamanho do
                  mostrador, como na prévia: 19% nos pequenos e 18% nos
                  demais, com a unidade entre 8 e 13 px.
                  */
                  final d = caixa.maxWidth;
                  final naComposicao = formato != null;
                  final fonteValor = !analogico
                      ? (secundario == null ? 64.0 : 44.0)
                      : naComposicao
                      ? d * (formato == _Formato.small ? .19 : .18)
                      : 25.0;
                  final fonteUnidade = naComposicao
                      ? (d * .047).clamp(8.0, 13.0)
                      : 12.0;
                  return Align(
                    alignment: analogico
                        ? const Alignment(0, .58)
                        : Alignment.center,
                    child: FractionallySizedBox(
                      widthFactor: .55,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _texto(dado.valor),
                              style: TextStyle(
                                fontSize: fonteValor,
                                fontFamily: paleta.visual?.fonte,
                                fontWeight: FontWeight.w800,
                                height: 1,
                                color: face?.numeros ?? paleta.texto,
                              ),
                            ),
                          ),
                          Text(
                            dado.unidade,
                            style: TextStyle(
                              color: face?.numeros ?? paleta.suave,
                              fontSize: fonteUnidade,
                            ),
                          ),
                          if (secundario != null)
                            Text(
                              _texto(secundario!.valor, 0, ' rpm'),
                              style: TextStyle(
                                color: paleta.destaque,
                                fontSize: fonteUnidade,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Medida {
  const _Medida(
    this.nome,
    this.unidade,
    this.valor,
    this.min,
    this.max, {
    this.alerta,
  });
  final String nome, unidade;
  final double? valor, alerta;
  final double min, max;
  bool get disponivel => valor?.isFinite ?? false;
  double proporcao(double numero) =>
      ((numero - min) / (max - min)).clamp(0.0, 1.0);
  double get progresso => disponivel ? proporcao(valor!) : 0;
}

class _Paleta {
  const _Paleta(
    this.fundo,
    this.mostrador,
    this.linha,
    this.texto,
    this.suave,
    this.destaque, [
    this.visual,
  ]);
  final Color fundo, mostrador, linha, texto, suave, destaque;
  final _VisualPainel? visual;

  static _Paleta doEstilo(EstiloPainel estilo) {
    final base = switch (estilo._arranjo) {
      _Arranjo.analogico || _Arranjo.dupla || _Arranjo.giro => const _Paleta(
        Color(0xFF182431),
        Color(0xFF101B26),
        Color(0xFF455969),
        Color(0xFFF4EEE2),
        Color(0xFFBDCDCE),
        Color(0xFFFFAD78),
      ),
      _Arranjo.digital ||
      _Arranjo.panorama ||
      _Arranjo.alto ||
      _Arranjo.viagem => const _Paleta(
        Color(0xFF092733),
        Color(0xFF103845),
        Color(0xFF275763),
        Color(0xFFECFAFB),
        Color(0xFFA1C8CD),
        Color(0xFF77D6D0),
      ),
      _Arranjo.retro || _Arranjo.orbita => const _Paleta(
        Color(0xFF29231E),
        Color(0xFF201B17),
        Color(0xFF534336),
        Color(0xFFFFBF82),
        Color(0xFFE5BAA0),
        Color(0xFFFF9A54),
      ),
      _Arranjo.esportivo || _Arranjo.pista => const _Paleta(
        Color(0xFF101D2E),
        Color(0xFF14253A),
        Color(0xFF2D435D),
        Color(0xFFF1F6FF),
        Color(0xFF9BB2CD),
        Color(0xFFFF9B59),
      ),
    };
    final visual = _VisualPainel.doEstilo(estilo);
    if (visual == null) return base;
    final fundo = Color(visual.fundo);
    final luz = Color(visual.luz);
    return _Paleta(
      fundo,
      Color.lerp(fundo, luz, .24)!,
      Color.lerp(luz, base.suave, .26)!,
      base.texto,
      base.suave,
      estilo.destaque == null ? base.destaque : Color(estilo.destaque!),
      visual,
    );
  }
}

const _corAlerta = Color(0xFFFC746F);

/// Cores e fonte de um painel, usadas fora dele para combinar com o estilo.
class TemaPainel {
  const TemaPainel({
    required this.fundo,
    required this.superficie,
    required this.borda,
    required this.texto,
    required this.suave,
    required this.destaque,
    this.fonte,
  });

  final Color fundo, superficie, borda, texto, suave, destaque;
  final String? fonte;
}

class _Barra extends CustomPainter {
  const _Barra(
    this.dado,
    this.paleta,
    this.segmentada, {
    required this.angular,
  });
  final _Medida dado;
  final _Paleta paleta;
  final bool segmentada;
  final bool angular;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    void faixa(double inicio, double fim, Color cor) {
      final rect = Rect.fromLTRB(
        size.width * inicio,
        0,
        size.width * fim,
        size.height,
      );
      if (angular) {
        final recuo = rect.width * .16;
        final segmento = Path()
          ..moveTo(rect.left + recuo, rect.top)
          ..lineTo(rect.right, rect.top)
          ..lineTo(rect.right - recuo, rect.bottom)
          ..lineTo(rect.left, rect.bottom)
          ..close();
        canvas.drawPath(segmento, paint..color = cor);
        return;
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        paint..color = cor,
      );
    }

    final alerta = dado.alerta == null ? 1.0 : dado.proporcao(dado.alerta!);
    if (!segmentada) {
      faixa(0, 1, paleta.linha);
      if (alerta < 1) faixa(alerta, 1, _corAlerta.withAlpha(95));
      if (dado.progresso > 0)
        faixa(
          0,
          dado.progresso,
          dado.progresso >= alerta ? _corAlerta : paleta.destaque,
        );
      return;
    }
    const partes = 24;
    for (var i = 0; i < partes; ++i) {
      final inicio = i / partes;
      final aceso = (i + .5) / partes <= dado.progresso;
      final cor = inicio >= alerta
          ? (aceso ? _corAlerta : _corAlerta.withAlpha(95))
          : (aceso ? paleta.destaque : paleta.linha);
      faixa(inicio, (i + .76) / partes, cor);
    }
  }

  @override
  bool shouldRepaint(covariant _Barra oldDelegate) => true;
}

class _FaceMostrador {
  const _FaceMostrador(this.luz, this.sombra, this.numeros, this.ponteiro);
  final Color luz, sombra, numeros, ponteiro;
  static _FaceMostrador? para(_Formato? formato) => switch (formato) {
    _Formato.sun => const _FaceMostrador(
      Color(0xFFFFDD67),
      Color(0xFFEC981A),
      Color(0xFF251408),
      Color(0xFFC22E26),
    ),
    _Formato.ivory => const _FaceMostrador(
      Color(0xFFF6F1DF),
      Color(0xFFA7A394),
      Color(0xFF192125),
      Color(0xFF952B27),
    ),
    _Formato.cobalt => const _FaceMostrador(
      Color(0xFF275E86),
      Color(0xFF14253D),
      Color(0xFFE3F3FF),
      Color(0xFFFF9A72),
    ),
    _ => null,
  };
}

class _Circulo extends CustomPainter {
  const _Circulo(
    this.dado,
    this.paleta,
    this.analogico,
    this.secundario,
    this.face,
  );
  final _Medida dado;
  final _Paleta paleta;
  final bool analogico;
  final _Medida? secundario;
  final _FaceMostrador? face;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final raio = size.shortestSide * .45;
    if (raio < 4) return;
    final inicio = math.pi * .77;
    final arco = math.pi * 1.46;
    final contorno = Rect.fromCircle(center: centro, radius: raio);
    final tinta = Paint();
    final aro = paleta.visual?.aro ?? _Aro.liso;
    tinta.color = paleta.mostrador;
    if (face != null) {
      tinta.shader = RadialGradient(
        center: const Alignment(-.28, -.42),
        colors: [face!.luz, face!.sombra],
      ).createShader(Rect.fromCircle(center: centro, radius: raio * 1.07));
    }
    if (aro == _Aro.facetado) {
      final poligono = Path();
      for (var i = 0; i < 10; i++) {
        final angulo = math.pi * (i / 5 - .1);
        final ponto =
            centro +
            Offset(math.cos(angulo), math.sin(angulo)) * (raio * 1.095);
        if (i == 0) {
          poligono.moveTo(ponto.dx, ponto.dy);
        } else {
          poligono.lineTo(ponto.dx, ponto.dy);
        }
      }
      poligono.close();
      canvas.drawPath(poligono, tinta);
      tinta.shader = null;
      canvas.drawPath(
        poligono,
        tinta
          ..style = PaintingStyle.stroke
          ..color = paleta.linha
          ..strokeWidth = 1.5,
      );
    } else {
      canvas.drawCircle(centro, raio * 1.07, tinta);
      tinta.shader = null;
      if (aro != _Aro.liso) {
        tinta
          ..style = PaintingStyle.stroke
          ..color = paleta.linha
          ..strokeWidth = raio * .022;
        canvas.drawCircle(centro, raio * 1.065, tinta);
        if (aro == _Aro.duplo) canvas.drawCircle(centro, raio * 1.025, tinta);
      }
    }
    void trilha(double de, double ate, Color cor) {
      canvas.drawArc(
        contorno,
        inicio + arco * de,
        arco * (ate - de),
        false,
        tinta
          ..color = cor
          ..style = PaintingStyle.stroke
          ..strokeWidth = raio * (analogico ? .035 : .07)
          ..strokeCap = StrokeCap.round,
      );
    }

    trilha(0, 1, face?.numeros ?? paleta.linha);
    if (dado.alerta case final alerta?)
      trilha(dado.proporcao(alerta), 1, _corAlerta);
    if (!analogico && dado.progresso > 0)
      trilha(0, dado.progresso, paleta.destaque);
    if (secundario case final rpm?) {
      final faixaInterna = Rect.fromCircle(center: centro, radius: raio * .53);
      tinta
        ..style = PaintingStyle.stroke
        ..strokeWidth = raio * .045;
      canvas.drawArc(
        faixaInterna,
        inicio,
        arco,
        false,
        tinta..color = paleta.linha,
      );
      if (rpm.progresso > 0) {
        final cor = rpm.valor! >= rpm.alerta! ? _corAlerta : paleta.suave;
        canvas.drawArc(
          faixaInterna,
          inicio,
          arco * rpm.progresso,
          false,
          tinta..color = cor,
        );
      }
    }
    final marcas = aro == _Aro.circular ? 40 : 24;
    for (var i = 0; i <= marcas; ++i) {
      final angulo = inicio + arco * i / marcas;
      final vetor = Offset(math.cos(angulo), math.sin(angulo));
      final principal = i % (marcas ~/ 4) == 0;
      canvas.drawLine(
        centro + vetor * raio * .9,
        centro + vetor * raio * (principal ? .77 : .84),
        tinta
          ..color = face?.numeros ?? (principal ? paleta.suave : paleta.linha)
          ..strokeWidth = principal ? 2 : 1,
      );
      if (principal) {
        final escala = dado.unidade == 'rpm' ? 1000 : 1;
        final n = (dado.min + (dado.max - dado.min) * i / marcas) / escala;
        final texto = TextPainter(
          text: TextSpan(
            text: '${n.round()}',
            style: TextStyle(
              color: face?.numeros ?? paleta.suave,
              fontSize: raio * .114,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        texto.paint(
          canvas,
          centro +
              vetor * raio * .65 -
              Offset(texto.width / 2, texto.height / 2),
        );
        texto.dispose();
      }
    }
    if (analogico && dado.unidade == 'rpm') {
      final texto = TextPainter(
        text: TextSpan(
          text: '×1000',
          style: TextStyle(
            color: face?.numeros ?? paleta.suave,
            fontSize: raio * .105,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      texto.paint(
        canvas,
        centro - Offset(texto.width / 2, raio * .46 + texto.height / 2),
      );
      texto.dispose();
    }
    if (analogico && dado.disponivel) {
      final angulo = inicio + arco * dado.progresso;
      final vetor = Offset(math.cos(angulo), math.sin(angulo));
      canvas.drawLine(
        centro - vetor * raio * .13,
        centro + vetor * raio * .7,
        tinta
          ..color = face?.ponteiro ?? paleta.destaque
          ..strokeWidth = raio * .045,
      );
      canvas.drawCircle(centro, raio * .07, tinta..style = PaintingStyle.fill);
    }
  }

  @override
  bool shouldRepaint(covariant _Circulo oldDelegate) => true;
}
