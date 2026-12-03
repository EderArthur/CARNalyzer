part of '../main.dart';

class PaginaSobre extends StatelessWidget {
  final VoidCallback? onVersao;

  const PaginaSobre({super.key, this.onVersao});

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
                  'Versão $versaoApp',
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
            const Align(
              alignment: Alignment.centerLeft,
              child: RotuloCampo('BAIXAR O APP'),
            ),
            const SizedBox(height: 8),
            CartaoDownload(key: CartaoDownload.chave),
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

/// Controlador único do download da atualização. Vive fora do ciclo de vida da
/// tela, então o download continua mesmo se o usuário trocar de aba ou de app.
class ControladorAtualizacao extends ChangeNotifier {
  ControladorAtualizacao._();
  static final ControladorAtualizacao instancia = ControladorAtualizacao._();

  StreamSubscription<OtaEvent>? _sub;
  double? progresso;
  String? etapa;
  String? erroDownload;

  void baixar(String apkUrl, String paginaFallback) {
    if (_sub != null) return;
    erroDownload = null;
    progresso = 0;
    etapa = 'Baixando atualização...';
    notifyListeners();
    try {
      _sub = OtaUpdate()
          .execute(apkUrl, destinationFilename: 'carnalyzer.apk')
          .listen(
            (event) {
              switch (event.status) {
                case OtaStatus.DOWNLOADING:
                  progresso = (double.tryParse(event.value ?? '') ?? 0) / 100;
                  etapa = 'Baixando atualização...';
                case OtaStatus.INSTALLING:
                case OtaStatus.INSTALLATION_DONE:
                  progresso = null;
                  etapa = 'Confirme a instalação na tela do Android.';
                  _esperarVoltaDoInstalador();
                case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
                  _sub = null;
                  progresso = null;
                  etapa = null;
                  erroDownload =
                      'Permita que o CARNalyzer instale apps e toque em '
                      'Atualizar de novo.';
                case OtaStatus.CANCELED:
                  _sub = null;
                  progresso = null;
                  etapa = null;
                default:
                  _sub = null;
                  progresso = null;
                  etapa = null;
                  erroDownload =
                      'Não foi possível baixar a atualização. Verifique a '
                      'internet e tente de novo.';
              }
              notifyListeners();
            },
            onError: (Object error) {
              debugPrint('Falha na atualização dentro do app: $error');
              _sub = null;
              progresso = null;
              etapa = null;
              notifyListeners();
              _abrirPagina(paginaFallback);
            },
            onDone: () {
              _sub = null;
            },
          );
    } catch (error) {
      debugPrint('Falha ao iniciar a atualização: $error');
      _sub = null;
      progresso = null;
      etapa = null;
      notifyListeners();
      _abrirPagina(paginaFallback);
    }
  }

  AppLifecycleListener? _volta;

  /*
  O Android não avisa quando a instalação é cancelada. Se o app voltar para
  a frente, a instalação não aconteceu (instalada, o app teria reiniciado),
  então o cartão volta ao normal e dá para tentar de novo.
  */
  void _esperarVoltaDoInstalador() {
    _volta ??= AppLifecycleListener(
      onResume: () {
        _volta?.dispose();
        _volta = null;
        _sub?.cancel();
        _sub = null;
        progresso = null;
        etapa = null;
        notifyListeners();
      },
    );
  }

  Future<void> _abrirPagina(String link) async {
    await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
  }
}

class CartaoDownload extends StatefulWidget {
  const CartaoDownload({super.key});

  /// Usada para rolar a tela Sobre até o download.
  static final chave = GlobalKey();

  @override
  State<CartaoDownload> createState() => _CartaoDownloadState();
}

class _CartaoDownloadState extends State<CartaoDownload> {
  bool _verificando = false;
  VersaoPublicada? _ultima;
  String? _erro;

  /// Dispara o download pelo controlador único, que continua mesmo se o
  /// usuário trocar de tela ou de app.
  void _atualizar(VersaoPublicada versao) {
    final apk = versao.linkApk;
    if (apk == null) {
      _abrir(versao.linkPagina);
      return;
    }
    setState(() => _erro = null);
    ControladorAtualizacao.instancia.baixar(apk, versao.linkPagina);
  }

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
    setState(() {
      _verificando = true;
      _erro = null;
    });
    try {
      final ultima = await buscarUltimaVersao();
      if (!mounted) return;
      setState(() => _ultima = ultima);
    } catch (error) {
      debugPrint('Não foi possível verificar atualizações: $error');
      if (!mounted) return;
      setState(
        () => _erro = error is FormatException
            ? error.message
            : 'Sem conexão com o GitHub. Verifique a internet e tente de novo.',
      );
    } finally {
      if (mounted) setState(() => _verificando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    final plataforma = _plataformaAtual;
    final titulo = switch (plataforma) {
      _Plataforma.android => 'App Android • versão $versaoApp',
      _Plataforma.web || _Plataforma.webIphone => 'Versão web • $versaoApp',
      _Plataforma.outra => 'Versão $versaoApp',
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
              listenable: ControladorAtualizacao.instancia,
              builder: (context, _) {
                final ctrl = ControladorAtualizacao.instancia;
                if (ctrl.etapa != null) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ctrl.etapa!, style: textoStyle),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: ctrl.progresso,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      if (ctrl.progresso != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${(ctrl.progresso! * 100).round()}%',
                          style: textoStyle,
                        ),
                      ],
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (ctrl.erroDownload != null) ...[
                      Text(ctrl.erroDownload!, style: textoStyle),
                      const SizedBox(height: 8),
                    ],
                    if (_ultima != null && _ultima!.maisNovaQueInstalada)
                      FilledButton.icon(
                        onPressed: () => _atualizar(_ultima!),
                        icon: const Icon(Icons.system_update, size: 18),
                        label: Text('Atualizar para ${_ultima!.versao}'),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: _verificando ? null : _verificar,
                        icon: _verificando
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh, size: 18),
                        label: Text(
                          _verificando
                              ? 'Verificando...'
                              : 'Verificar atualização',
                        ),
                      ),
                  ],
                );
              },
            ),
            if (_ultima != null && !_ultima!.maisNovaQueInstalada) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: CoresAplicacao.green,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text('Você está na versão mais recente.', style: textoStyle),
                ],
              ),
            ],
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

/*
Novidades da última versão, abertas pela notificação de versão nova. A tela
Sobre rola até o download antes, então ao fechar com o X o botão de
atualizar já está à vista.
*/
Future<void> mostrarNovidades(BuildContext context) async {
  // Já deixa o botão "Atualizar para" pronto no cartão de download.
  final cartao = CartaoDownload.chave.currentState;
  if (cartao is _CartaoDownloadState && !cartao._verificando) {
    unawaited(cartao._verificar());
  }
  final alvo = CartaoDownload.chave.currentContext;
  if (alvo != null) {
    await Scrollable.ensureVisible(
      alvo,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      alignment: .15,
    );
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => const _DialogoNovidades(),
  );
}

class _DialogoNovidades extends StatefulWidget {
  const _DialogoNovidades();

  @override
  State<_DialogoNovidades> createState() => _DialogoNovidadesState();
}

class _DialogoNovidadesState extends State<_DialogoNovidades> {
  late final Future<VersaoPublicada> _versao = buscarUltimaVersao();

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
                snap.hasData
                    ? 'Novidades da ${snap.data!.versao}'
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
              return const Text(
                'Tem uma versão nova do CARNalyzer. Feche este aviso e toque '
                'em atualizar.',
              );
            }
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: itens,
              ),
            );
          },
        ),
      ),
    );
  }
}
