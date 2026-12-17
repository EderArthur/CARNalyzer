part of '../main.dart';

class PaginaSobre extends StatelessWidget {
  final VoidCallback? onVersao;

  /// Mostra o banner do piloto no fim da página, longe das abas.
  final bool mostrarAnuncio;

  const PaginaSobre({super.key, this.onVersao, this.mostrarAnuncio = false});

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

    // Textos e botões desta tela não precisam de seleção; sem ela,
    // os toques (como na versão do app) não viram seleção de texto.
    return SelectionContainer.disabled(
      child: ConteudoPagina(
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
            GestureDetector(
              onTap: onVersao,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Text(
                  'Versão $rotuloVersaoApp',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 19),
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
            Align(
              alignment: Alignment.centerLeft,
              child: RotuloCampo(
                Atualizador.suportado ? 'ATUALIZAR O APP' : 'BAIXAR O APP',
              ),
            ),
            const SizedBox(height: 8),
            CartaoDownload(key: CartaoDownload.chave),
            const SizedBox(height: 20),
            const Align(
              alignment: Alignment.centerLeft,
              child: RotuloCampo('PLANOS'),
            ),
            const SizedBox(height: 8),
            const CartaoPlanos(),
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
                  LinhaEquipe(
                    'Mobile Integration',
                    'Wagnus Corrêa',
                    ultima: true,
                  ),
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
            const SizedBox(height: 10),
            const CartaoTermos(),
            const SizedBox(height: 28),
            BannerPiloto(visivel: mostrarAnuncio),
          ],
        ),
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
  final bool ultima;

  const LinhaEquipe(this.role, this.name, {super.key, this.ultima = false});

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final textColor = Theme.of(context).colorScheme.onSurface;
    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        border: ultima
            ? null
            : Border(
                bottom: BorderSide(
                  color: isLight
                      ? CoresAplicacao.lightBorder
                      : CoresAplicacao.border,
                ),
              ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              role,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: mutedColor, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              name,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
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

enum _Plataforma { web, webIphone, android, outra }

_Plataforma get _plataformaAtual {
  if (kIsWeb) {
    return defaultTargetPlatform == TargetPlatform.iOS || navegadorApple()
        ? _Plataforma.webIphone
        : _Plataforma.web;
  }
  return defaultTargetPlatform == TargetPlatform.android
      ? _Plataforma.android
      : _Plataforma.outra;
}

class CartaoDownload extends StatefulWidget {
  const CartaoDownload({super.key});

  /// Usada para rolar a tela Sobre até o download.
  static final chave = GlobalKey();

  @override
  State<CartaoDownload> createState() => _CartaoDownloadState();
}

class _CartaoDownloadState extends State<CartaoDownload> {
  bool _consultou = false;
  String? _erro;

  Future<void> _abrir(String link) async {
    final opened = await launchUrl(
      Uri.parse(link),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      mostrarAviso(
        context,
        'Não foi possível abrir o link.',
        tipo: TipoAviso.erro,
      );
    }
  }

  Future<void> _verificar() async {
    setState(() => _erro = null);
    try {
      final nova = await Atualizador.instancia.verificar(forcar: true);
      if (mounted) setState(() => _consultou = true);
      if (nova != null) await rolarAteAtualizacao();
    } catch (error) {
      debugPrint('Não foi possível verificar atualizações: $error');
      if (!mounted) return;
      setState(
        () => _erro = error is FormatException
            ? error.message
            : 'Sem conexão com o GitHub. Verifique a internet e tente de novo.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    final plataforma = _plataformaAtual;
    final titulo = switch (plataforma) {
      _Plataforma.android => 'App Android • versão $rotuloVersaoApp',
      _Plataforma.web ||
      _Plataforma.webIphone => 'Versão web • $rotuloVersaoApp',
      _Plataforma.outra => 'Versão $rotuloVersaoApp',
    };
    final tituloStyle = TextStyle(
      color: palette.texto,
      fontSize: 14,
      fontWeight: FontWeight.w800,
    );
    final textoStyle = TextStyle(color: palette.textoSuave, fontSize: 12);

    return CartaoInformativo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                plataforma == _Plataforma.android
                    ? Icons.android
                    : plataforma == _Plataforma.outra
                    ? Icons.computer
                    : Icons.language,
                color: palette.destaque,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(titulo, style: tituloStyle)),
            ],
          ),
          const SizedBox(height: 10),
          if (plataforma == _Plataforma.android) ...[
            Text(
              'Confira se existe uma versão mais nova publicada.',
              style: textoStyle,
            ),
            const SizedBox(height: 10),
            ListenableBuilder(
              listenable: Atualizador.instancia,
              builder: (context, _) {
                final atualizador = Atualizador.instancia;
                final nova = atualizador.disponivel;
                if (nova != null) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.new_releases_outlined,
                            color: palette.destaque,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Versão ${nova.rotulo} disponível',
                              style: tituloStyle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      PainelAtualizacao(versao: nova),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OutlinedButton.icon(
                      onPressed: atualizador.verificando ? null : _verificar,
                      icon: atualizador.verificando
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh, size: 18),
                      label: Text(
                        atualizador.verificando
                            ? 'Verificando...'
                            : 'Verificar atualização',
                      ),
                    ),
                    if (_consultou && _erro == null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            color: CoresAplicacao.green,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Você está na versão mais recente.',
                            style: textoStyle,
                          ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
            if (_erro != null) ...[
              const SizedBox(height: 8),
              Text(
                _erro!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ],
          ] else if (plataforma == _Plataforma.webIphone) ...[
            Text(
              'Para usar como app no iPhone: no Safari, toque em Compartilhar '
              'e depois em "Adicionar à Tela de Início". O Safari não tem '
              'Bluetooth, então use a simulação e a análise de arquivos.',
              style: textoStyle,
            ),
          ] else
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const SizedBox(
                    width: 104,
                    height: 104,
                    child: CodigoQr(dados: linkQrDownload),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('App para Android', style: tituloStyle),
                      const SizedBox(height: 4),
                      Text(
                        'Aponte a câmera do celular para o código e instale '
                        'o APK mais recente.',
                        style: textoStyle,
                      ),
                      TextButton.icon(
                        onPressed: () => _abrir(linkQrDownload),
                        icon: const Icon(Icons.download_outlined, size: 18),
                        label: const Text('Abrir página de download'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          if (versaoWebPublicada &&
              plataforma != _Plataforma.web &&
              plataforma != _Plataforma.webIphone) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => _abrir(linkVersaoWeb),
              icon: const Icon(Icons.language, size: 18),
              label: const Text('Abrir versão web (iPhone e computador)'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Desenha um QR code a partir de um texto, sem imagens externas.
class CodigoQr extends StatelessWidget {
  final String dados;

  const CodigoQr({super.key, required this.dados});

  @override
  Widget build(BuildContext context) {
    final image = QrImage(
      QrCode.fromData(data: dados, errorCorrectLevel: QrErrorCorrectLevel.M),
    );
    return Semantics(
      label: 'QR code para $dados',
      child: CustomPaint(painter: _PintorQr(image)),
    );
  }
}

class _PintorQr extends CustomPainter {
  final QrImage image;

  _PintorQr(this.image);

  @override
  void paint(Canvas canvas, Size size) {
    final count = image.moduleCount;
    final cell = size.shortestSide / count;
    final paint = Paint()..color = Colors.black;
    for (var y = 0; y < count; y++) {
      for (var x = 0; x < count; x++) {
        if (image.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell + .5, cell + .5),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PintorQr oldDelegate) =>
      oldDelegate.image != image;
}

/// Rola a tela Sobre até o cartão "Atualizar o app", se ele estiver aberto.
Future<void> rolarAteAtualizacao() async {
  final alvo = CartaoDownload.chave.currentContext;
  if (alvo == null || !alvo.mounted) return;
  await Scrollable.ensureVisible(
    alvo,
    duration: const Duration(milliseconds: 400),
    curve: Curves.easeOutCubic,
    alignment: .1,
  );
}

/*
Novidades da última versão, abertas pela notificação de versão nova. A tela
Sobre rola até o cartão "Atualizar o app", onde fica o progresso do
download, e a janela já traz o botão "Atualizar agora".
*/
Future<void> mostrarNovidades(BuildContext context) async {
  if (Atualizador.instancia.disponivel == null) {
    try {
      await Atualizador.instancia.verificar(forcar: true);
    } catch (_) {}
  }
  await rolarAteAtualizacao();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => const _DialogoNovidades(),
  );
}

/// Na primeira abertura depois de atualizar, mostra o que mudou.
Future<void> mostrarNovidadesDaVersaoInstalada(BuildContext context) =>
    showDialog<void>(
      context: context,
      builder: (context) =>
          const _DialogoNovidades(versao: versaoApp, podeAtualizar: false),
    );

class _DialogoNovidades extends StatefulWidget {
  const _DialogoNovidades({this.versao, this.podeAtualizar = true});

  /// Versão das notas. Nula mostra a última publicada.
  final String? versao;
  final bool podeAtualizar;

  @override
  State<_DialogoNovidades> createState() => _DialogoNovidadesState();
}

class _DialogoNovidadesState extends State<_DialogoNovidades> {
  late final Future<VersaoPublicada> _versao = buscarUltimaVersao(
    versao: widget.versao,
  );

  /// Barra de rolagem sempre visível, para mostrar que há mais embaixo.
  final _rolagem = ScrollController();

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  /*
  Converte o markdown simples das notas. A parte de como instalar fica de
  fora, porque o botão de atualizar está logo atrás.
  */
  List<Widget> _notas(String markdown, TextStyle? titulo) {
    final itens = <Widget>[];
    for (final linha in markdown.split(RegExp(r'\r?\n'))) {
      final texto = linha.trim();
      if (texto.isEmpty) continue;
      if (texto.startsWith('#')) {
        final nome = texto.replaceFirst(RegExp(r'^#+\s*'), '');
        if (nome.toLowerCase().startsWith('como instalar')) break;
        itens.add(
          Padding(
            padding: EdgeInsets.only(top: itens.isEmpty ? 0 : 14, bottom: 4),
            child: Text(nome, style: titulo),
          ),
        );
        continue;
      }
      final item = texto.startsWith('- ') || texto.startsWith('* ');
      final limpo = (item ? texto.substring(2) : texto)
          .replaceAll('**', '')
          .replaceAll('`', '');
      itens.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: item
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  '),
                    Expanded(child: Text(limpo)),
                  ],
                )
              : Text(limpo),
        ),
      );
    }
    return itens;
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 12, 8, 0),
      title: FutureBuilder<VersaoPublicada>(
        future: _versao,
        builder: (context, snap) => Row(
          children: [
            Expanded(
              child: Text(
                !widget.podeAtualizar
                    ? 'Novidades desta versão'
                    : snap.hasData
                    ? 'Novidades da ${snap.data!.rotulo}'
                    : 'Novidades',
              ),
            ),
            IconButton(
              tooltip: 'Fechar',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
      content: SizedBox(
        width: 460,
        child: FutureBuilder<VersaoPublicada>(
          future: _versao,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final itens = snap.hasData
                ? _notas(
                    snap.data!.notas,
                    tema.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : const <Widget>[];
            if (itens.isEmpty) {
              return Text(
                widget.podeAtualizar
                    ? 'Tem uma versão nova do CARNalyzer.'
                    : 'Você está na versão $rotuloVersaoApp do CARNalyzer.',
              );
            }
            return Scrollbar(
              controller: _rolagem,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _rolagem,
                padding: const EdgeInsets.only(right: 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: itens,
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        if (widget.podeAtualizar &&
            Atualizador.suportado &&
            Atualizador.instancia.disponivel != null)
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              unawaited(Atualizador.instancia.atualizarAgora());
            },
            icon: const Icon(Icons.system_update, size: 18),
            label: const Text('Atualizar agora'),
          ),
      ],
    );
  }
}

/*
Situação da versão nova e os botões para atualizar. O mesmo controlador
serve o aviso de Sobre, o do menu inicial e a janela de novidades, então
todos mostram o mesmo andamento.
*/
class PainelAtualizacao extends StatelessWidget {
  const PainelAtualizacao({super.key, required this.versao});

  final VersaoPublicada versao;

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    final textoStyle = TextStyle(color: palette.textoSuave, fontSize: 12);
    return ListenableBuilder(
      listenable: Atualizador.instancia,
      builder: (context, _) {
        final atualizador = Atualizador.instancia;
        final etapa = atualizador.etapa;
        final tamanho = versao.tamanhoApk == null
            ? ''
            : ' (cerca de ${(versao.tamanhoApk! / 1048576).round()} MB)';
        final situacao = switch (etapa) {
          EtapaAtualizacao.baixando =>
            atualizador.instalaAoTerminar
                ? 'Baixando. O instalador abre quando terminar.'
                : 'Baixando em segundo plano.',
          EtapaAtualizacao.pronta =>
            'Pronta para instalar. Já foi baixada, a instalação abre na hora.',
          EtapaAtualizacao.abrindoInstalador =>
            'Confirme a instalação na tela do Android.',
          EtapaAtualizacao.nenhuma =>
            'O download começa quando você tocar em atualizar$tamanho.',
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(situacao, style: textoStyle),
            if (etapa == EtapaAtualizacao.baixando) ...[
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: atualizador.progresso,
                minHeight: 6,
                borderRadius: BorderRadius.circular(6),
              ),
            ],
            if (atualizador.erro != null) ...[
              const SizedBox(height: 6),
              Text(
                atualizador.erro!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.icon(
                  onPressed:
                      etapa == EtapaAtualizacao.abrindoInstalador ||
                          (etapa == EtapaAtualizacao.baixando &&
                              atualizador.instalaAoTerminar)
                      ? null
                      : atualizador.atualizarAgora,
                  icon: const Icon(Icons.system_update, size: 18),
                  label: const Text('Atualizar agora'),
                ),
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => const _DialogoNovidades(),
                  ),
                  child: const Text('Novidades'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Aviso de versão nova no menu inicial.
class CartaoVersaoNova extends StatelessWidget {
  const CartaoVersaoNova({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Atualizador.suportado) return const SizedBox.shrink();
    final palette = PaletaApp.of(context);
    return ListenableBuilder(
      listenable: Atualizador.instancia,
      builder: (context, _) {
        final nova = Atualizador.instancia.disponivel;
        if (nova == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: CartaoInformativo(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.new_releases_outlined, color: palette.destaque),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Versão ${nova.rotulo} disponível',
                        style: TextStyle(
                          color: palette.texto,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                PainelAtualizacao(versao: nova),
              ],
            ),
          ),
        );
      },
    );
  }
}

/*
Proposta comercial da Sprint 5, mostrada só como informação. Nada aqui
cobra, libera ou bloqueia recurso: todos os recursos atuais continuam
gratuitos e as ofertas pagas estão identificadas como propostas.
*/
class CartaoPlanos extends StatelessWidget {
  const CartaoPlanos({super.key});

  static const _planos = [
    (
      'Gratuito',
      'Disponível',
      'Tudo o que o app já faz hoje, incluindo comparação de sessões e '
          'exportação em PDF, Excel e CSV. No Android, Logs e Sobre mostram '
          'um banner de teste.',
    ),
    (
      'Pro',
      'Proposta',
      'R\$ 14,90 por mês ou R\$ 119,90 por ano, com teste gratuito de 7 '
          'dias. Sem anúncios e com recursos de análise profissional ainda '
          'a validar.',
    ),
    (
      'Kit e equipes',
      'Proposta',
      'Módulo pronto com o firmware gravado e licenças para equipes '
          'universitárias, oficinas e instituições.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return CartaoInformativo(
      padding: EdgeInsets.zero,
      // Material próprio para o toque do ExpansionTile aparecer sobre o cartão.
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 14),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            leading: const Icon(
              Icons.workspace_premium_outlined,
              color: CoresAplicacao.orange,
            ),
            title: const Text(
              'Gratuito, Pro e Kit',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            subtitle: Text(
              'O app segue gratuito. Pro e Kit ainda são propostas.',
              style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12),
            ),
            children: [
              for (final (nome, situacao, texto) in _planos)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            nome,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: situacao == 'Proposta'
                                    ? esquema.outline
                                    : CoresAplicacao.green,
                              ),
                            ),
                            child: Text(
                              situacao,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: situacao == 'Proposta'
                                    ? esquema.onSurfaceVariant
                                    : CoresAplicacao.green,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        texto,
                        style: TextStyle(
                          color: esquema.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                'Valores de referência, sujeitos a validação. Não há compra nem '
                'assinatura dentro do app nesta versão.',
                style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 11),
              ),
              const _BotaoPrivacidadeAnuncios(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aparece só onde a lei pede um jeito de rever o consentimento de anúncios.
class _BotaoPrivacidadeAnuncios extends StatefulWidget {
  const _BotaoPrivacidadeAnuncios();

  @override
  State<_BotaoPrivacidadeAnuncios> createState() =>
      _BotaoPrivacidadeAnunciosState();
}

class _BotaoPrivacidadeAnunciosState extends State<_BotaoPrivacidadeAnuncios> {
  late final Future<bool> _necessario = PrivacidadeAnuncios.opcoesNecessarias();

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _necessario,
    builder: (context, snap) => snap.data != true
        ? const SizedBox.shrink()
        : Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: PrivacidadeAnuncios.mostrarOpcoes,
              icon: const Icon(Icons.privacy_tip_outlined, size: 18),
              label: const Text('Privacidade dos anúncios'),
            ),
          ),
  );
}
