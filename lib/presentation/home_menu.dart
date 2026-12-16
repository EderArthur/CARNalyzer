part of '../main.dart';

/// Tela de entrada exibida depois do carregamento, com atalhos para as
/// principais áreas do app.
class MenuPrincipal extends StatelessWidget {
  final ValueChanged<int> onAbrir;
  final VoidCallback? onVersao;

  const MenuPrincipal({super.key, required this.onAbrir, this.onVersao});

  static const _itens = [
    (
      0,
      Icons.directions_car_filled_outlined,
      'Veículo',
      'Modelo, conexão ESP32 e alertas',
    ),
    (
      1,
      Icons.monitor_heart_outlined,
      'Telemetria',
      'Painel ao vivo, gráficos e gravação',
    ),
    (2, Icons.list_alt_outlined, 'Logs', 'Sessões gravadas e exportação'),
    (3, Icons.info_outline, 'Sobre', 'Equipe, recursos e download'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.escuro
                  ? const Color(0xFF0B1630)
                  : const Color(0xFFDDE7F3),
              palette.fundo,
            ],
          ),
        ),
        child: SafeArea(
          child: ConteudoPagina(
            maxWidth: 520,
            child: Column(
              children: [
                const SizedBox(height: 24),
                LogoCarnalyzer(size: 84, palette: palette),
                const SizedBox(height: 16),
                Text(
                  'CARNalyzer',
                  style: TextStyle(
                    color: palette.texto,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Telemetria veicular via ESP32',
                  style: TextStyle(color: palette.textoSuave, fontSize: 14),
                ),
                const SizedBox(height: 28),
                const CartaoVersaoNova(),
                for (final (aba, icon, titulo, descricao) in _itens) ...[
                  _BotaoMenu(
                    icon: icon,
                    titulo: titulo,
                    descricao: descricao,
                    destaque: aba == 1,
                    onTap: () => onAbrir(aba),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: onVersao,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      'Versão $rotuloVersaoApp',
                      style: TextStyle(color: palette.textoSuave, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BotaoMenu extends StatelessWidget {
  final IconData icon;
  final String titulo;
  final String descricao;
  final bool destaque;
  final VoidCallback onTap;

  const _BotaoMenu({
    required this.icon,
    required this.titulo,
    required this.descricao,
    required this.destaque,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    final cor = destaque ? CoresAplicacao.orange : palette.destaque;
    return Material(
      color: destaque ? cor.withValues(alpha: .14) : palette.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: destaque ? cor.withValues(alpha: .6) : palette.borda,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: cor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: TextStyle(
                        color: palette.texto,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      descricao,
                      style: TextStyle(color: palette.textoSuave, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: palette.textoSuave),
            ],
          ),
        ),
      ),
    );
  }
}
