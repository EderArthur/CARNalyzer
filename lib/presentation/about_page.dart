part of '../main.dart';

class PaginaSobre extends StatelessWidget {
  const PaginaSobre({super.key});

  Future<void> _abrirRepositorio(BuildContext context) async {
    final opened = await launchUrl(
      Uri.parse('https://github.com/EderArthur/CARNalyzer'),
      mode: LaunchMode.externalApplication,
    );

    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o repositório.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final textColor = Theme.of(context).colorScheme.onSurface;
    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final surfaceColor = isLight
        ? CoresAplicacao.lightSurface
        : CoresAplicacao.surface;
    final borderColor = isLight
        ? CoresAplicacao.lightBorder
        : CoresAplicacao.border;

    return ConteudoPagina(
        child: Column(
          children: [
            const SizedBox(height: 16),
            LogoCarnalyzer(size: 76, palette: PaletaApp.of(context)),
            const SizedBox(height: 12),
            Text(
              'CARNalyzer',
              style: TextStyle(
                color: textColor,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'STELLANTIS TEST TOOL',
              style: TextStyle(
                color: CoresAplicacao.yellow,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 25),
            CartaoInformativo(
              child: Column(
                children: [
                  Text(
                    '"Monitoramento e análise de dados\nveiculares em tempo real"',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Desenvolvido sob padrões restritos de engenharia\n'
                    'automotiva para validação e testes de pista.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: mutedColor,
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Align(
              alignment: Alignment.centerLeft,
              child: RotuloCampo('RECURSOS'),
            ),
            const SizedBox(height: 8),
            const CartaoInformativo(
              child: Column(
                children: [
                  _ItemRecurso(
                    Icons.bluetooth_connected,
                    'Telemetria ao vivo via ESP32 BLE',
                  ),
                  _ItemRecurso(
                    Icons.dashboard_customize_outlined,
                    'Painel configurável com sinais do DBC',
                  ),
                  _ItemRecurso(
                    Icons.show_chart,
                    'Gráficos com até oito sinais, cursor e zoom',
                  ),
                  _ItemRecurso(
                    Icons.file_open_outlined,
                    'Importação de capturas ASC e BLF',
                  ),
                  _ItemRecurso(
                    Icons.storage_outlined,
                    'Histórico em SQLite local com exportação',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Align(
              alignment: Alignment.centerLeft,
              child: RotuloCampo('EQUIPE TÉCNICA'),
            ),
            const SizedBox(height: 8),
            const CartaoInformativo(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  LinhaEquipe('Scrum Master', 'Eder Arthur'),
                  LinhaEquipe('Hardware', 'Lucas Bispo'),
                  LinhaEquipe('Software', 'Luiz Henrique'),
                  LinhaEquipe('Mobile Integration', 'Wagnus'),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: CoresAplicacao.orange.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.account_tree_outlined,
                      color: CoresAplicacao.orange,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Repositório\ndo Projeto',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _abrirRepositorio(context),
                    child: const Text(
                      'Acessar repositório',
                      style: TextStyle(
                        color: CoresAplicacao.orange,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
    );
  }
}

class CartaoInformativo extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const CartaoInformativo({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: isLight ? CoresAplicacao.lightSurface : CoresAplicacao.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isLight ? CoresAplicacao.lightBorder : CoresAplicacao.border,
        ),
      ),
      child: child,
    );
  }
}

class LinhaEquipe extends StatelessWidget {
  final String role;
  final String name;

  const LinhaEquipe(this.role, this.name, {super.key});

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final textColor = Theme.of(context).colorScheme.onSurface;
    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isLight ? CoresAplicacao.lightBorder : CoresAplicacao.border,
          ),
        ),
      ),
      child: Row(
        children: [
          Text(role, style: TextStyle(color: mutedColor, fontSize: 13)),
          const Spacer(),
          Text(
            name,
            style: TextStyle(
              color: textColor,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemRecurso extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ItemRecurso(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: palette.destaque),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: palette.texto, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
