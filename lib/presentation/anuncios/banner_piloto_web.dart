import 'package:flutter/widgets.dart';

/// Na web não há anúncios: o banner não ocupa espaço.
class BannerPiloto extends StatelessWidget {
  const BannerPiloto({super.key, required this.visivel});

  final bool visivel;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Na web não há consentimento de anúncios para gerenciar.
class PrivacidadeAnuncios {
  PrivacidadeAnuncios._();

  static Future<bool> opcoesNecessarias() async => false;

  static Future<void> mostrarOpcoes() async {}
}
