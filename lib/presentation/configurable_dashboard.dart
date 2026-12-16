part of '../main.dart';

class ConfigurableTelemetryDashboard extends StatelessWidget {
  final DashboardController controller;
  final bool isDarkMode;
  final LogAnalysisController? analysis;

  /// Cores do painel escolhido, aplicadas aos cartões do modo Simples.
  final TemaPainel? temaSimples;

  const ConfigurableTelemetryDashboard({
    super.key,
    required this.controller,
    required this.isDarkMode,
    this.analysis,
    this.temaSimples,
  });

  TemaPainel? get _tema =>
      controller.mode == DashboardMode.common ? temaSimples : null;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<DashboardMode>(
          segments: const [
            ButtonSegment(
              value: DashboardMode.common,
              label: Text('Simples'),
              icon: Icon(Icons.directions_car_outlined),
            ),
            ButtonSegment(
              value: DashboardMode.expert,
              label: Text('Expert'),
              icon: Icon(Icons.tune),
            ),
          ],
          selected: {controller.mode},
          onSelectionChanged: (value) => controller.setMode(value.single),
        ),
        const SizedBox(height: 8),
        if (controller.mode == DashboardMode.expert) ...[
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                label: Text('Cartões'),
                icon: Icon(Icons.dashboard_outlined),
              ),
              ButtonSegment(
                value: true,
                label: Text('Gráfico'),
                icon: Icon(Icons.multiline_chart),
              ),
            ],
            selected: {controller.expertGraph},
            onSelectionChanged: (value) =>
                controller.setExpertGraph(value.single),
          ),
          const SizedBox(height: 8),
        ],
        if (controller.mode == DashboardMode.expert && controller.expertGraph)
          SignalGraphView(controller: controller, analysis: analysis)
        else ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  controller.mode == DashboardMode.common
                      ? 'Seu painel de condução'
                      : controller.catalog == null
                      ? 'Carregando DBC…'
                      : '${controller.catalog!.signals.length} sinais do DBC',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              TextButton.icon(
                onPressed:
                    controller.cards.length >= DashboardController.maxCards ||
                        (controller.mode == DashboardMode.expert &&
                            controller.catalog == null)
                    ? null
                    : () => _editDashboardCard(context, controller),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Adicionar'),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opções do painel',
                onSelected: (_) async {
                  final restore = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Restaurar este painel?'),
                      content: Text(
                        controller.mode == DashboardMode.common
                            ? 'Os cinco indicadores padrão serão restaurados.'
                            : 'Os cartões padrão do modo Expert serão restaurados.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancelar'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Restaurar'),
                        ),
                      ],
                    ),
                  );
                  if (restore == true) controller.restoreDefaults();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'restore',
                    child: Text('Restaurar painel'),
                  ),
                ],
              ),
            ],
          ),
          if (controller.loadError != null)
            Row(
              children: [
                Expanded(child: Text(controller.loadError!)),
                TextButton(
                  onPressed: () => controller.initialize(),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          if (controller.saveError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                controller.saveError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (controller.cards.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Adicione um indicador para montar este painel.',
                textAlign: TextAlign.center,
              ),
            ),
          _FundoDoTema(
            tema: _tema,
            child: LayoutBuilder(
              builder: (context, constraints) => Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final card in controller.cards)
                    SizedBox(
                      width:
                          card.display == DashboardDisplay.chart ||
                              card.display == DashboardDisplay.odometer ||
                              constraints.maxWidth < 290
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 10) / 2,
                      child: _DashboardSignalCard(
                        card: card,
                        controller: controller,
                        isDarkMode: isDarkMode,
                        tema: _tema,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '— indica sinal indisponível ou sem atualização há mais de 5 s.',
            style: TextStyle(fontSize: 11),
          ),
        ],
      ],
    ),
  );
}

/// Fundo com a cor do painel escolhido em volta dos cartões.
class _FundoDoTema extends StatelessWidget {
  const _FundoDoTema({required this.tema, required this.child});

  final TemaPainel? tema;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tema = this.tema;
    if (tema == null) return child;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tema.fundo,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tema.borda),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: tema.texto, fontFamily: tema.fonte),
        child: IconTheme.merge(
          data: IconThemeData(color: tema.suave),
          child: child,
        ),
      ),
    );
  }
}

class _DashboardSignalCard extends StatelessWidget {
  final DashboardCardConfig card;
  final DashboardController controller;
  final bool isDarkMode;
  final TemaPainel? tema;
  const _DashboardSignalCard({
    required this.card,
    required this.controller,
    required this.isDarkMode,
    this.tema,
  });

  @override
  Widget build(BuildContext context) {
    final reading = controller.reading(card.signalKey);
    final available = reading?.value != null;
    final value = reading?.value ?? 0;
    final unit = controller.unit(card.signalKey);
    final signal =
        controller.catalog?.signals[card.signalKey] ??
        controller.catalog?.signals[DashboardController.commonBindings[card
            .signalKey]];
    final tema = this.tema;
    final color = tema?.destaque ?? Theme.of(context).colorScheme.primary;
    final menu = PopupMenuButton<String>(
      tooltip: 'Configurar ${card.title}',
      icon: const Icon(Icons.more_vert, size: 17),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 140),
      onSelected: (action) {
        switch (action) {
          case 'edit':
            _editDashboardCard(context, controller, existing: card);
          case 'up':
            controller.moveCard(card.id, -1);
          case 'down':
            controller.moveCard(card.id, 1);
          case 'remove':
            final mode = controller.mode;
            controller.removeCard(card.id);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Indicador removido'),
                // Com o botão Desfazer o aviso não sumiria sozinho.
                persist: false,
                duration: const Duration(seconds: 4),
                action: SnackBarAction(
                  label: 'Desfazer',
                  onPressed: () {
                    controller.setMode(mode);
                    controller.putCard(card);
                  },
                ),
              ),
            );
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'edit', child: Text('Editar')),
        PopupMenuItem(value: 'up', child: Text('Mover para cima')),
        PopupMenuItem(value: 'down', child: Text('Mover para baixo')),
        PopupMenuItem(value: 'remove', child: Text('Remover')),
      ],
    );
    Widget body;
    if (card.display == DashboardDisplay.gauge) {
      body = Stack(
        children: [
          CartaoMedidor(
            label: card.title,
            value: value,
            unit: unit,
            color: color,
            progress: available
                ? ((value - card.minimum) / (card.maximum - card.minimum))
                      .clamp(0.0, 1.0)
                : 0,
            isDarkMode: isDarkMode,
            available: available,
            decimals: card.decimals,
            tema: tema,
          ),
          Positioned(
            top: 0,
            right: 0,
            child: SizedBox(width: 32, height: 32, child: menu),
          ),
        ],
      );
    } else {
      body = Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tema?.superficie ?? Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: tema?.borda ?? Theme.of(context).dividerColor,
          ),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    card.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
                SizedBox(width: 28, height: 28, child: menu),
              ],
            ),
            Text(
              available
                  ? '${value.toStringAsFixed(card.decimals)}${unit.isEmpty ? '' : ' $unit'}'
                  : '—',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: tema?.destaque,
                fontFamily: card.display == DashboardDisplay.odometer
                    ? 'monospace'
                    : tema?.fonte,
              ),
            ),
            if (reading?.label != null)
              Text(reading!.label!, style: const TextStyle(fontSize: 11)),
            if (card.display == DashboardDisplay.odometer)
              const Text(
                'Leitura absoluta do sinal',
                style: TextStyle(fontSize: 11),
              ),
            if (card.display == DashboardDisplay.chart) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 110,
                width: double.infinity,
                child: CustomPaint(
                  painter: _DashboardChartPainter(
                    points: available ? controller.history(card.signalKey) : [],
                    minimum: card.minimum,
                    maximum: card.maximum,
                    color: color,
                    grid: Theme.of(context).dividerColor,
                  ),
                ),
              ),
              Text(
                '${card.minimum} a ${card.maximum} $unit • últimas 120 amostras',
                style: const TextStyle(fontSize: 11),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              reading?.simulation == true
                  ? 'SIMULAÇÃO'
                  : available
                  ? 'Sinal recebido'
                  : 'Sem sinal',
              style: const TextStyle(fontSize: 10.5),
            ),
          ],
        ),
      );
    }
    return Tooltip(
      message: signal == null
          ? card.title
          : '${signal.messageName} · ${signal.hexId}\n${signal.name}\n${signal.comment}',
      child: body,
    );
  }
}

class _DashboardChartPainter extends CustomPainter {
  final List<({DateTime at, double value})> points;
  final double minimum;
  final double maximum;
  final Color color;
  final Color grid;
  _DashboardChartPainter({
    required this.points,
    required this.minimum,
    required this.maximum,
    required this.color,
    required this.grid,
  });
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      canvas.drawLine(
        Offset(0, size.height * i / 4),
        Offset(size.width, size.height * i / 4),
        gridPaint,
      );
    }
    if (points.isNotEmpty) {
      final start = points.first.at.millisecondsSinceEpoch;
      final span = (points.last.at.millisecondsSinceEpoch - start).clamp(
        1,
        9007199254740991,
      );
      final path = Path();
      for (var i = 0; i < points.length; i++) {
        final x =
            size.width * (points[i].at.millisecondsSinceEpoch - start) / span;
        final y =
            size.height *
            (1 -
                ((points[i].value - minimum) / (maximum - minimum)).clamp(
                  0.0,
                  1.0,
                ));
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
        if (points.length == 1) {
          canvas.drawCircle(Offset(x, y), 3, Paint()..color = color);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DashboardChartPainter old) => true;
}

Future<void> _editDashboardCard(
  BuildContext context,
  DashboardController controller, {
  DashboardCardConfig? existing,
}) async {
  String? signalKey = existing?.signalKey;
  signalKey ??= await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _DashboardSignalPicker(controller: controller),
  );
  if (signalKey == null || !context.mounted) return;
  final result = await showDialog<DashboardCardConfig>(
    context: context,
    builder: (context) => _DashboardCardEditor(
      controller: controller,
      signalKey: signalKey!,
      existing: existing,
    ),
  );
  if (result != null && context.mounted) {
    try {
      controller.putCard(result);
    } on FormatException catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

class _DashboardSignalPicker extends StatefulWidget {
  final DashboardController controller;
  final Set<String>? messageKeys;
  const _DashboardSignalPicker({required this.controller, this.messageKeys});
  @override
  State<_DashboardSignalPicker> createState() => _DashboardSignalPickerState();
}

class _DashboardSignalPickerState extends State<_DashboardSignalPicker> {
  String query = '';
  bool _supportedOnly = true;
  bool _presentOnly = true;
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final keys = controller.mode == DashboardMode.common
        ? DashboardController.commonUnits.keys.toList()
        : controller.catalog!.signals.values
              .where(
                (signal) =>
                    (!_supportedOnly || signal.supported) &&
                    (!_presentOnly ||
                        widget.messageKeys == null ||
                        widget.messageKeys!.contains(
                          '${signal.messageId}:${signal.extended ? 1 : 0}',
                        )),
              )
              .where(
                (signal) =>
                    '${signal.name} ${signal.messageName} ${signal.hexId} ${signal.unit}'
                        .toLowerCase()
                        .contains(query),
              )
              .map((signal) => signal.key)
              .toList();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.85,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Escolher sinal',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar seleção',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              if (controller.mode == DashboardMode.expert)
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Buscar sinal, mensagem ou CAN ID',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) =>
                      setState(() => query = value.trim().toLowerCase()),
                ),
              if (controller.mode == DashboardMode.expert)
                Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('Só compatíveis'),
                      selected: _supportedOnly,
                      onSelected: (value) =>
                          setState(() => _supportedOnly = value),
                    ),
                    if (widget.messageKeys != null)
                      FilterChip(
                        label: const Text('IDs presentes no arquivo'),
                        selected: _presentOnly,
                        onSelected: (value) =>
                            setState(() => _presentOnly = value),
                      ),
                  ],
                ),
              Expanded(
                child: keys.isEmpty
                    ? const Center(child: Text('Nenhum sinal encontrado.'))
                    : ListView.builder(
                        itemCount: keys.length,
                        itemBuilder: (context, index) {
                          final key = keys[index];
                          final signal = controller.catalog?.signals[key];
                          final common = commonDashboardDefaults
                              .where((card) => card.signalKey == key)
                              .firstOrNull;
                          final supported = signal?.supported ?? common != null;
                          return ListTile(
                            enabled: supported,
                            title: Text(
                              common?.title ?? signal!.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              signal == null
                                  ? controller.unit(key)
                                  : '${signal.messageName} · ${signal.hexId} · ${signal.unit}${supported ? '' : '\n${signal.unsupportedReason}'}',
                            ),
                            onTap: supported
                                ? () => Navigator.pop(context, key)
                                : null,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardCardEditor extends StatefulWidget {
  final DashboardController controller;
  final String signalKey;
  final DashboardCardConfig? existing;
  const _DashboardCardEditor({
    required this.controller,
    required this.signalKey,
    this.existing,
  });
  @override
  State<_DashboardCardEditor> createState() => _DashboardCardEditorState();
}

class _DashboardCardEditorState extends State<_DashboardCardEditor> {
  final form = GlobalKey<FormState>();
  late final TextEditingController title;
  late final TextEditingController minimum;
  late final TextEditingController maximum;
  late final TextEditingController decimals;
  late DashboardDisplay display;
  @override
  void initState() {
    super.initState();
    final signal = widget.controller.catalog?.signals[widget.signalKey];
    final common = commonDashboardDefaults
        .where((card) => card.signalKey == widget.signalKey)
        .firstOrNull;
    final config = widget.existing;
    title = TextEditingController(
      text: config?.title ?? common?.title ?? signal?.name ?? 'Indicador',
    );
    minimum = TextEditingController(
      text: '${config?.minimum ?? common?.minimum ?? signal?.minimum ?? 0}',
    );
    final min = double.parse(minimum.text);
    final max = config?.maximum ?? common?.maximum ?? signal?.maximum ?? 100;
    maximum = TextEditingController(text: '${max > min ? max : min + 1}');
    decimals = TextEditingController(
      text: '${config?.decimals ?? common?.decimals ?? 2}',
    );
    display = config?.display ?? common?.display ?? DashboardDisplay.value;
  }

  double? number(String? value) =>
      double.tryParse((value ?? '').replaceAll(',', '.'));
  @override
  void dispose() {
    title.dispose();
    minimum.dispose();
    maximum.dispose();
    decimals.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Configurar indicador'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 14,
            children: [
              TextFormField(
                controller: title,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'Título'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Informe um título'
                    : null,
              ),
              DropdownButtonFormField<DashboardDisplay>(
                initialValue: display,
                decoration: const InputDecoration(labelText: 'Visualização'),
                items: const [
                  DropdownMenuItem(
                    value: DashboardDisplay.value,
                    child: Text('Valor numérico'),
                  ),
                  DropdownMenuItem(
                    value: DashboardDisplay.gauge,
                    child: Text('Medidor'),
                  ),
                  DropdownMenuItem(
                    value: DashboardDisplay.odometer,
                    child: Text('Hodômetro'),
                  ),
                  DropdownMenuItem(
                    value: DashboardDisplay.chart,
                    child: Text('Gráfico'),
                  ),
                ],
                onChanged: (value) => setState(() => display = value!),
              ),
              TextFormField(
                controller: decimals,
                decoration: const InputDecoration(
                  labelText: 'Casas decimais (0 a 4)',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  final count = int.tryParse(value ?? '');
                  return count == null || count < 0 || count > 4
                      ? 'Use de 0 a 4'
                      : null;
                },
              ),
              if (display == DashboardDisplay.gauge ||
                  display == DashboardDisplay.chart) ...[
                TextFormField(
                  controller: minimum,
                  decoration: const InputDecoration(
                    labelText: 'Mínimo da escala',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  validator: (value) => number(value)?.isFinite != true
                      ? 'Informe um número válido'
                      : null,
                ),
                TextFormField(
                  controller: maximum,
                  decoration: const InputDecoration(
                    labelText: 'Máximo da escala',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  validator: (value) =>
                      number(value)?.isFinite != true ||
                          number(value)! <=
                              (number(minimum.text) ?? double.infinity)
                      ? 'Deve ser maior que o mínimo'
                      : null,
                ),
              ],
              if (display == DashboardDisplay.odometer)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Mostra a leitura absoluta do sinal, na unidade do DBC. Não acumula nem integra velocidade.',
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (!form.currentState!.validate()) return;
          Navigator.pop(
            context,
            DashboardCardConfig(
              id:
                  widget.existing?.id ??
                  '${DateTime.now().microsecondsSinceEpoch}',
              signalKey: widget.signalKey,
              title: title.text.trim(),
              display: display,
              minimum: number(minimum.text)!,
              maximum: number(maximum.text)!,
              decimals: int.parse(decimals.text),
            ),
          );
        },
        child: const Text('Salvar'),
      ),
    ],
  );
}
