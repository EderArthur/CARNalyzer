/*
Banner do piloto de anúncios. No navegador não existe AdMob, então a versão
web usa um banner vazio e o pacote de anúncios nem entra no build da web.
*/
export 'banner_piloto_android.dart'
    if (dart.library.js_interop) 'banner_piloto_web.dart';
