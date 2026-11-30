import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Tokens visuais resolvidos para o tema atual.
///
/// Evita repetir `isLight ? CoresAplicacao.lightX : CoresAplicacao.x` em cada
/// widget: use `PaletaApp.of(context)`.
@immutable
class PaletaApp {
  final bool escuro;
  final Color fundo;
  final Color superficie;
  final Color superficie2;
  final Color borda;
  final Color texto;
  final Color textoSuave;
  final Color destaque;

  const PaletaApp._({
    required this.escuro,
    required this.fundo,
    required this.superficie,
    required this.superficie2,
    required this.borda,
    required this.texto,
    required this.textoSuave,
    required this.destaque,
  });

  static const escura = PaletaApp._(
    escuro: true,
    fundo: CoresAplicacao.background,
    superficie: CoresAplicacao.surface,
    superficie2: CoresAplicacao.surface2,
    borda: Color(0xFF3A3F4B),
    texto: CoresAplicacao.text,
    textoSuave: Color(0xFF9AA0AA),
    destaque: CoresAplicacao.orange,
  );

  static const clara = PaletaApp._(
    escuro: false,
    fundo: CoresAplicacao.lightBackground,
    superficie: CoresAplicacao.lightSurface,
    superficie2: CoresAplicacao.lightSurface2,
    borda: CoresAplicacao.lightBorder,
    texto: CoresAplicacao.lightText,
    textoSuave: CoresAplicacao.lightMuted,
    destaque: CoresAplicacao.primaryBlue,
  );

  static PaletaApp of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? escura : clara;
}

class TemaAplicacao {
  const TemaAplicacao._();

  static ThemeData construir({required bool escuro}) {
    final p = escuro ? PaletaApp.escura : PaletaApp.clara;
    final base = ThemeData(
      useMaterial3: true,
      brightness: escuro ? Brightness.dark : Brightness.light,
    );
    final scheme = escuro
        ? const ColorScheme.dark(
            primary: CoresAplicacao.orange,
            onPrimary: Colors.white,
            secondary: CoresAplicacao.mint,
            surface: CoresAplicacao.surface,
            onSurface: CoresAplicacao.text,
            onSurfaceVariant: CoresAplicacao.muted,
            surfaceContainerHighest: Color(0xFF141821),
            error: CoresAplicacao.red,
          )
        : const ColorScheme.light(
            primary: CoresAplicacao.primaryBlue,
            onPrimary: Colors.white,
            secondary: CoresAplicacao.tangerine,
            surface: CoresAplicacao.lightSurface,
            onSurface: CoresAplicacao.lightText,
            onSurfaceVariant: CoresAplicacao.lightMuted,
            surfaceContainerHighest: Color(0xFFDDE7F3),
            error: Color(0xFFC62828),
          );
    final radius12 = BorderRadius.circular(12);
    final shape12 = RoundedRectangleBorder(borderRadius: radius12);

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: p.fundo,
      canvasColor: p.fundo,
      dividerColor: p.borda,
      textTheme: base.textTheme.apply(
        bodyColor: p.texto,
        displayColor: p.texto,
        decorationColor: p.texto,
      ),
      iconTheme: IconThemeData(color: p.texto),
      cardTheme: CardThemeData(
        color: p.superficie,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.borda),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.superficie2,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        titleTextStyle: TextStyle(
          color: p.texto,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.superficie2,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape12,
        backgroundColor: escuro ? const Color(0xFF23262E) : p.texto,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.superficie,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: BorderSide(color: p.borda),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: BorderSide(color: p.borda),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: shape12,
          minimumSize: const Size(64, 44),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: shape12,
          minimumSize: const Size(64, 44),
          side: BorderSide(color: p.borda),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: shape12,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: escuro ? const Color(0xFF101114) : Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: .18),
        height: 66,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? p.texto
                : p.textoSuave,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : p.textoSuave,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: escuro ? const Color(0xFF101114) : Colors.white,
        indicatorColor: scheme.primary.withValues(alpha: .18),
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: p.textoSuave),
        selectedLabelTextStyle: TextStyle(
          color: p.texto,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(color: p.textoSuave, fontSize: 12),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : null,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: escuro ? const Color(0xFF2A2D35) : p.texto,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: CoresAplicacao.orange,
        selectionColor: CoresAplicacao.orange.withValues(alpha: .22),
        selectionHandleColor: CoresAplicacao.orange,
      ),
      dataTableTheme: DataTableThemeData(
        headingTextStyle: TextStyle(
          color: p.texto,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
        dataTextStyle: TextStyle(color: p.texto, fontSize: 12),
        dividerThickness: .6,
      ),
    );
  }
}
