import 'package:flutter/material.dart';

import '../models/imported_log.dart';
import '../services/log_analysis_controller.dart';

class LogImportPanel extends StatelessWidget {
  final LogAnalysisController controller;
  final VoidCallback? onOpened;
  final Future<bool> Function()? onPick;
  const LogImportPanel({
    super.key,
    required this.controller,
    this.onOpened,
    this.onPick,
  });
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Analisar um arquivo',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            const Text(
              'Abra logs ASC (ASCII) ou BLF do computador ou celular. O arquivo original permanece intacto.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: controller.loading
                  ? null
                  : () async {
                      if (await (onPick?.call() ?? controller.pickAndOpen())) {
                        onOpened?.call();
                      }
                    },
              icon: const Icon(Icons.folder_open),
              label: const Text('Abrir ASC / BLF'),
            ),
            if (controller.loading) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: controller.progress > 0 ? controller.progress : null,
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${controller.stage} • ${(controller.progress * 100).round()}%',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  TextButton(
                    onPressed: controller.cancel,
                    child: const Text('Cancelar abertura'),
                  ),
                ],
              ),
            ],
            if (controller.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  controller.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (controller.log != null) ...[
              const Divider(),
              Text(
                controller.log!.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                '${controller.log!.format} • ${controller.log!.count} frames • ${controller.log!.duration.toStringAsFixed(1)} s • ${controller.log!.channelCounts.length} canais',
                style: const TextStyle(fontSize: 11),
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () {
                      controller.setSource(true);
                      onOpened?.call();
                    },
                    icon: const Icon(Icons.show_chart),
                    label: const Text('Analisar gráficos'),
                  ),
                  TextButton.icon(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => SizedBox(
                        height: MediaQuery.sizeOf(context).height * 0.85,
                        child: ImportedFramesPanel(log: controller.log!),
                      ),
                    ),
                    icon: const Icon(Icons.list_alt),
                    label: const Text('Ver frames'),
                  ),
                  TextButton(
                    onPressed: controller.loading ? null : controller.closeFile,
                    child: const Text('Fechar arquivo'),
                  ),
                ],
              ),
              if (controller.log!.ignored > 0)
                Text(
                  '${controller.log!.ignored} eventos não CAN / não suportados não entram nas curvas.',
                  style: const TextStyle(fontSize: 11),
                ),
              if (controller.log!.fdFrames > 0)
                const Text(
                  'Frames CAN FD estão preservados na lista; o DBC clássico atual não os decodifica nas curvas.',
                  style: TextStyle(fontSize: 11),
                ),
            ],
          ],
        ),
      ),
    ),
  );
}

class ImportedFramesPanel extends StatefulWidget {
  final ImportedLog log;
  const ImportedFramesPanel({super.key, required this.log});
  @override
  State<ImportedFramesPanel> createState() => _ImportedFramesPanelState();
}

class _ImportedFramesPanelState extends State<ImportedFramesPanel> {
  final TextEditingController _search = TextEditingController();
  List<int>? _indices;
  bool _filtering = false;
  int _generation = 0;
  String? _error;
  @override
  void dispose() {
    _generation++;
    _search.dispose();
    super.dispose();
  }

  Future<void> _filter(String value) async {
    final generation = ++_generation;
    if (value.trim().isEmpty) {
      setState(() {
        _indices = null;
        _filtering = false;
        _error = null;
      });
      return;
    }
    final id = int.tryParse(
      value.trim().replaceFirst(RegExp(r'^0x', caseSensitive: false), ''),
      radix: 16,
    );
    if (id == null) {
      setState(() {
        _error = 'Use um CAN ID hexadecimal, como 38D.';
        _filtering = false;
      });
      return;
    }
    setState(() {
      _filtering = true;
      _error = null;
    });
    final indices = <int>[];
    for (var i = 0; i < widget.log.count; i++) {
      if (widget.log.idAt(i) == id) indices.add(i);
      if (i % 16384 == 0) {
        await Future<void>.delayed(Duration.zero);
        if (!mounted || generation != _generation) return;
      }
    }
    if (mounted && generation == _generation) {
      setState(() {
        _indices = indices;
        _filtering = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Frames do arquivo',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Fechar frames',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Filtrar CAN ID (hexadecimal)',
              hintText: '38D — pressione Enter',
              errorText: _error,
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Filtrar frames',
                    onPressed: () => _filter(_search.text),
                    icon: const Icon(Icons.search),
                  ),
                  IconButton(
                    tooltip: 'Limpar filtro',
                    onPressed: () {
                      _search.clear();
                      _filter('');
                    },
                    icon: const Icon(Icons.clear),
                  ),
                ],
              ),
            ),
            onSubmitted: _filter,
          ),
          if (_filtering) const LinearProgressIndicator(),
          Text(
            '${_indices?.length ?? widget.log.count} frames • tempos em segundos',
            style: const TextStyle(fontSize: 11),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _indices?.length ?? widget.log.count,
              itemBuilder: (context, position) {
                final index = _indices?[position] ?? position;
                final frame = widget.log.frameAt(index);
                return ListTile(
                  dense: true,
                  title: Text(
                    '${widget.log.timeAt(index).toStringAsFixed(6)} s • CAN ${widget.log.channelAt(index)} • ${frame.formattedCanId}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                  subtitle: Text(
                    '${widget.log.flagsAt(index) & 4 != 0
                        ? 'FD'
                        : frame.extended
                        ? 'EXT'
                        : 'STD'} • DLC ${frame.dlc}${frame.remoteRequest ? ' • RTR' : ''}\n${frame.dataHex}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontFamily: 'monospace',
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
