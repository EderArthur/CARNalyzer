# Regras do encolhimento de código (R8) no APK de release.

# O WorkManager (usado pelo SDK de anúncios do Google) cria o banco dele
# por reflexão. Sem estas regras, o R8 remove a classe gerada e o app
# fecha ao abrir.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.** { *; }
-keep class androidx.room.** { *; }
-keep class androidx.startup.** { *; }

# SDK de anúncios do Google e plataforma de consentimento.
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.android.ump.** { *; }

# O AdMob carrega os anúncios num motor de JavaScript isolado do WebView.
-keep class androidx.javascriptengine.** { *; }
-keep class androidx.webkit.** { *; }
-keep class com.google.android.gms.internal.ads.** { *; }

# Drivers da serial USB (conexão do ESP32 pelo cabo), carregados por reflexão.
-keep class dev.bessems.usbserial.** { *; }
