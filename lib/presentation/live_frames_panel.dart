import 'package:flutter/material.dart';

import '../services/live_frame_buffer.dart';

class LiveFramesPanel extends StatefulWidget {
  final LiveFrameBuffer buffer;
  const LiveFramesPanel({super.key, required this.buffer});

  @override
  State<LiveFramesPanel> createState() => _LiveFramesPanelState();
}

class _LiveFramesPanelState extends State<LiveFramesPanel> {
  List<LiveFrame>? _paused;
  String _filter = '';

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
                  'Frames ao vivo',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const Text('Pausar a visualização não interrompe a gravação do log.'),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Filtrar ID ou dados',
              hintText: 'Ex.: 0x38D',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) =>
                setState(() => _filter = value.trim().toUpperCase()),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: widget.buffer,
              builder: (context, _) {
                final frames = (_paused ?? widget.buffer.frames)
                    .where(
                      (frame) =>
                          '${frame.label} ${frame.payload} ${frame.details}'
                              .toUpperCase()
                              .contains(_filter),
                    )
                    .toList();
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${widget.buffer.totalReceived} recebidos • ${frames.length} exibidos',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => setState(
                            () => _paused = _paused == null
                                ? widget.buffer.frames
                                : null,
                          ),
                          icon: Icon(
                            _paused == null ? Icons.pause : Icons.play_arrow,
                          ),
                          label: Text(_paused == null ? 'Pausar' : 'Continuar'),
                        ),
                      ],
                    ),
                    Text(
                      'Últimos ${widget.buffer.capacity} registros • mais recentes primeiro',
                      style: const TextStyle(fontSize: 11),
                    ),
                    if (frames.isEmpty)
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Aguardando frames correspondentes ao filtro.',
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.builder(
                          itemCount: frames.length,
                          itemBuilder: (context, index) {
                            final frame = frames[index];
                            final time = frame.receivedAt
                                .toLocal()
                                .toIso8601String()
                                .substring(11, 23);
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$time • ${frame.label}',
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    frame.details,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  SelectableText(
                                    frame.payload.isEmpty
                                        ? '(sem dados)'
                                        : frame.payload,
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                    ),
                                  ),
                                  const Divider(height: 8),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
