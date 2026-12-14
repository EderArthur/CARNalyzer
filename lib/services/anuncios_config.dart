/*
Configuração do piloto de anúncios da Sprint 5. O piloto usa só os IDs de
teste do Google: os anúncios reais ficam desligados até a conta do AdMob,
o consentimento e a política de privacidade estarem prontos.
*/

/// Liga o banner de teste em Logs e Sobre no Android.
const anunciosDoPilotoLigados = true;

/// Anúncios reais. Só ligar com o ID real preenchido e a conta aprovada.
const anunciosReaisLigados = false;

/// Bloco de banner de teste oficial do Google para Android.
const idBannerTesteAndroid = 'ca-app-pub-3940256099942544/9214589741';

/// Bloco de banner real do projeto. Vazio até a conta do AdMob existir.
const idBannerRealAndroid = '';

/*
Assinatura Pro proposta. Ainda não existe cobrança, então ninguém é Pro.
Quando existir, quem for Pro não faz nenhuma requisição de anúncio.
*/
const usuarioPro = false;

/// Bloco de anúncio a usar, ou nulo quando o banner não deve aparecer.
String? get idBannerAndroid {
  if (!anunciosDoPilotoLigados || usuarioPro) return null;
  if (!anunciosReaisLigados) return idBannerTesteAndroid;
  return idBannerRealAndroid.isEmpty ? null : idBannerRealAndroid;
}

/// Telas onde o banner pode aparecer: Logs (2) e Sobre (3), fora de gravação.
bool bannerPermitido({required int aba, required bool gravando}) =>
    (aba == 2 || aba == 3) && !gravando;
