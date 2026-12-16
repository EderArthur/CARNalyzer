import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../services/anuncios_config.dart';

/// Só o app Android pede anúncios. Testes automáticos nunca pedem.
bool get _plataformaComAnuncios =>
    !kIsWeb &&
    Platform.isAndroid &&
    !Platform.environment.containsKey('FLUTTER_TEST');

/*
Consentimento e inicialização do AdMob, feitos uma vez por abertura do app
e só quando o banner vai aparecer pela primeira vez. Onde a lei exige, o
Google mostra o formulário de consentimento antes do primeiro anúncio.
*/
class PrivacidadeAnuncios {
  PrivacidadeAnuncios._();

  static Future<bool>? _preparo;

  static Future<bool> preparar() => _preparo ??= _preparar();

  static Future<bool> _preparar() async {
    if (!_plataformaComAnuncios || idBannerAndroid == null) return false;
    try {
      final consulta = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () {
          ConsentForm.loadAndShowConsentFormIfRequired((erro) {
            if (erro != null) {
              debugPrint('Consentimento: ${erro.errorCode} ${erro.message}');
            }
            if (!consulta.isCompleted) consulta.complete();
          });
        },
        (erro) {
          debugPrint('Consentimento: ${erro.errorCode} ${erro.message}');
          if (!consulta.isCompleted) consulta.complete();
        },
      );
      await consulta.future;
      if (!await ConsentInformation.instance.canRequestAds()) return false;
      await MobileAds.instance.initialize();
      return true;
    } catch (erro) {
      debugPrint('Anúncios indisponíveis: $erro');
      return false;
    }
  }

  /// Indica se a pessoa precisa de um botão para rever o consentimento.
  static Future<bool> opcoesNecessarias() async {
    if (!_plataformaComAnuncios || idBannerAndroid == null) return false;
    try {
      await preparar();
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      return status == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  static Future<void> mostrarOpcoes() async {
    final fim = Completer<void>();
    ConsentForm.showPrivacyOptionsForm((erro) {
      if (erro != null) {
        debugPrint('Privacidade: ${erro.errorCode} ${erro.message}');
      }
      if (!fim.isCompleted) fim.complete();
    });
    await fim.future;
  }
}

/*
Banner adaptativo fixo do piloto. Só carrega quando está visível e a tela
dele é a da frente. Quando fica invisível (gravação, outra aba, outra tela
por cima), o anúncio é descartado. Sem anúncio, não ocupa espaço.
*/
class BannerPiloto extends StatefulWidget {
  const BannerPiloto({super.key, required this.visivel});

  final bool visivel;

  @override
  State<BannerPiloto> createState() => _BannerPilotoState();
}

class _BannerPilotoState extends State<BannerPiloto> {
  BannerAd? _anuncio;
  bool _carregado = false;
  bool _carregando = false;

  /// O AdMob não entregou anúncio: mostra o banner próprio do CARNalyzer.
  bool _falhou = false;
  int? _larguraPedida;

  bool get _deveMostrar =>
      widget.visivel && (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sincronizar();
  }

  @override
  void didUpdateWidget(BannerPiloto antigo) {
    super.didUpdateWidget(antigo);
    _sincronizar();
  }

  void _sincronizar() {
    if (!_plataformaComAnuncios) return;
    if (_deveMostrar) {
      unawaited(_carregar());
    } else {
      _descartar();
    }
  }

  Future<void> _carregar() async {
    // O banner fica dentro do conteúdo da página, que tem margens laterais.
    final largura = (MediaQuery.sizeOf(context).width - 40).truncate();
    if (_carregando ||
        _falhou ||
        (_anuncio != null && _larguraPedida == largura)) {
      return;
    }
    // Mudou a largura (girou a tela): troca o anúncio pelo do novo tamanho.
    _descartar();
    _carregando = true;
    _larguraPedida = largura;
    try {
      final id = idBannerAndroid;
      if (id == null || !await PrivacidadeAnuncios.preparar()) return;
      final tamanho = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
        largura,
      );
      if (!mounted || !_deveMostrar || tamanho == null) return;
      final anuncio = BannerAd(
        adUnitId: id,
        size: tamanho,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!mounted || !identical(ad, _anuncio)) return;
            setState(() {
              _carregado = true;
              _falhou = false;
            });
          },
          onAdFailedToLoad: (ad, erro) {
            debugPrint('Banner não carregou: ${erro.code} ${erro.message}');
            ad.dispose();
            if (mounted && identical(ad, _anuncio)) {
              setState(() {
                _anuncio = null;
                _carregado = false;
                _falhou = true;
              });
            }
          },
        ),
      );
      _anuncio = anuncio;
      await anuncio.load();
    } catch (erro) {
      debugPrint('Banner indisponível: $erro');
    } finally {
      _carregando = false;
    }
  }

  void _descartar() {
    final anuncio = _anuncio;
    _anuncio = null;
    _carregado = false;
    _larguraPedida = null;
    if (anuncio == null) return;
    // Descarta depois que o AdWidget sair da tela.
    WidgetsBinding.instance.addPostFrameCallback((_) => anuncio.dispose());
  }

  @override
  void dispose() {
    _anuncio?.dispose();
    _anuncio = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final anuncio = _anuncio;
    if (_falhou && _deveMostrar) return const _BannerProprio();
    if (anuncio == null || !_carregado || !_deveMostrar) {
      return const SizedBox.shrink();
    }
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        heightFactor: 1,
        child: SizedBox(
          width: anuncio.size.width.toDouble(),
          height: anuncio.size.height.toDouble(),
          child: AdWidget(ad: anuncio),
        ),
      ),
    );
  }
}

/*
Banner próprio do CARNalyzer, usado quando o AdMob não entrega anúncio. Ocupa
o mesmo lugar e segue as mesmas regras (só Logs e Sobre, nunca gravando) e
divulga a proposta do Pro. Não abre compra nem cobrança.
*/
class _BannerProprio extends StatelessWidget {
  const _BannerProprio();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ColoredBox(
      color: tema.scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(
              colors: [Color(0xFFFF7A00), Color(0xFFEF4D23)],
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.workspace_premium_outlined, color: Colors.white),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'CARNalyzer Pro: sem anúncios e com análise profissional. '
                  'Em breve.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Anúncio',
                  style: TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
