part of '../main.dart';

/// Resultado da tela do montador: o painel salvo ou o pedido de apagar.
class _ResultadoMontador {
  const _ResultadoMontador.salvar(PainelMontado this.painel) : apagar = false;
  const _ResultadoMontador.apagar() : painel = null, apagar = true;

  final PainelMontado? painel;
  final bool apagar;
}

/*
Tela para montar um painel próprio: escolhe a base, toca em cada espaço
para trocar a peça por uma de outro painel e vê o resultado ao vivo.
*/
class MontadorPainel extends StatefulWidget {
  const MontadorPainel({
    super.key,
    required this.inicial,
    this.podeApagar = false,
  });

  final PainelMontado inicial;
  final bool podeApagar;

  @override
  State<MontadorPainel> createState() => _MontadorPainelState();
}

class _MontadorPainelState extends State<MontadorPainel> {
  late PainelMontado _painel = widget.inicial;
  late final TextEditingController _nome = TextEditingController(
    text: widget.inicial.nome,
  );
  int _espaco = 0;

  static const _exemplo = _GaleriaEstilos._exemplo;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  String get _nomeAtual =>
      _nome.text.trim().isEmpty ? 'Meu painel' : _nome.text.trim();

  void _trocarBase(EstiloPainel base) {
    if (base == _painel.base) return;
    setState(() {
      _painel = _painel.comBase(base);
      _espaco = 0;
    });
  }

  Future<void> _escolherPeca(int espaco) async {
    setState(() => _espaco = espaco);
    final atual = _painel.pecaDoEspaco(espaco);
    final escolhida = await showModalBottomSheet<PecaPainel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0C0E13),
      builder: (_) => _CatalogoPecas(
        atual: atual,
        original: PecaPainel(_painel.base, espaco),
      ),
    );
    if (escolhida == null || !mounted) return;
    /*
    Se a peça nova consegue mostrar o que o espaço já mostrava, mantém o
    sinal; assim trocar o conta-giros continua mostrando o giro.
    */
    final sinal = escolhida.sinaisCompativeis.contains(atual.sinalAtual)
        ? atual.sinalAtual
        : null;
    setState(() {
      _painel = _painel.comPeca(espaco, escolhida.comSinal(sinal));
    });
  }

  void _trocarSinal(int espaco, SinalPainel sinal) => setState(() {
    _painel = _painel.comPeca(
      espaco,
      _painel.pecaDoEspaco(espaco).comSinal(sinal),
    );
  });

  void _salvar() => Navigator.of(
    context,
  ).pop(_ResultadoMontador.salvar(_painel.comNome(_nomeAtual)));

  Future<void> _apagar() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Apagar painel?'),
        content: Text('O painel "$_nomeAtual" será apagado.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (confirmar == true && mounted) {
      Navigator.of(context).pop(const _ResultadoMontador.apagar());
    }
  }

  Widget _previa() => ColoredBox(
    color: PainelCustomizado.corDeFundo(_painel.base),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: _AjusteTela(
        key: ValueKey('montador-${_painel.base.name}'),
        child: PainelCustomizado(
          estilo: _painel.base,
          montagem: _painel.comNome(_nomeAtual),
          destaqueEspaco: _espaco,
          leitura: _exemplo,
        ),
      ),
    ),
  );

  Widget _controles() {
    final bases = PainelMontado.basesDisponiveis;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        TextField(
          controller: _nome,
          maxLength: 24,
          decoration: const InputDecoration(labelText: 'Nome do painel'),
          onChanged: (_) => setState(() {}),
        ),
        const Text(
          'BASE',
          style: TextStyle(
            color: Color(0xFF7D828C),
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'A base define a posição dos espaços e o acabamento do painel.',
          style: TextStyle(color: Color(0xFF7D828C), fontSize: 12),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: bases.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) => ChoiceChip(
              label: Text(bases[i].rotulo),
              selected: bases[i] == _painel.base,
              onSelected: (_) => _trocarBase(bases[i]),
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'ESPAÇOS',
          style: TextStyle(
            color: Color(0xFF7D828C),
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Toque num espaço para trocar a peça. A peça se ajusta sozinha ao tamanho do espaço.',
          style: TextStyle(color: Color(0xFF7D828C), fontSize: 12),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _painel.quantidadeEspacos; i++) _espacoTile(i),
      ],
    );
  }

  Widget _espacoTile(int i) {
    final peca = _painel.pecaDoEspaco(i);
    final sinais = peca.sinaisCompativeis;
    return Card(
      color: i == _espaco ? const Color(0xFF151A22) : const Color(0xFF0F1217),
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _escolherPeca(i),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              SizedBox(
                width: 84,
                height: 60,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: IgnorePointer(
                    child: PreviaPeca(peca: peca, leitura: _exemplo),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}. ${peca.nome}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      peca.origem == _painel.base
                          ? 'Peça original da base'
                          : 'Do ${peca.origem.rotulo}',
                      style: const TextStyle(
                        color: Color(0xFF7D828C),
                        fontSize: 12,
                      ),
                    ),
                    /*
                    O sinal fica embaixo do nome para o texto ter a largura
                    toda, mesmo com as opções estreitas ao lado da prévia.
                    */
                    if (sinais.length > 1)
                      DropdownButton<SinalPainel>(
                        value: peca.sinalAtual,
                        isDense: true,
                        isExpanded: true,
                        underline: const SizedBox.shrink(),
                        items: [
                          for (final sinal in sinais)
                            DropdownMenuItem(
                              value: sinal,
                              child: Text(
                                sinal.rotulo,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (sinal) {
                          if (sinal != null) _trocarSinal(i, sinal);
                        },
                      )
                    else
                      Text(
                        'Mostra: ${peca.sinalAtual.rotulo}',
                        style: const TextStyle(
                          color: Color(0xFF7D828C),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    /*
    Enquanto a janela é redimensionada (como ao abrir o modo celular das
    ferramentas do navegador), ela passa por tamanhos quase zero por um
    instante. Nesses quadros não há o que desenhar.
    */
    if (MediaQuery.sizeOf(context).width < 240) {
      return const ColoredBox(color: Color(0xFF0C0E13));
    }
    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF28E06A),
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF0C0E13),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0C0E13),
          title: const Text('Montar painel'),
          actions: [
            if (widget.podeApagar)
              IconButton(
                onPressed: _apagar,
                tooltip: 'Apagar painel',
                icon: const Icon(Icons.delete_outline),
              ),
            TextButton.icon(
              onPressed: _salvar,
              icon: const Icon(Icons.check),
              label: const Text('Salvar'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, caixa) {
              // Em paisagem as opções ficam ao lado da prévia.
              if (caixa.maxWidth >= 900 || caixa.maxWidth > caixa.maxHeight) {
                return Row(
                  children: [
                    Expanded(child: _previa()),
                    SizedBox(
                      width: math.min(420, caixa.maxWidth * .48),
                      child: _controles(),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  SizedBox(height: caixa.maxHeight * .38, child: _previa()),
                  Expanded(child: _controles()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Catálogo com as peças de todos os painéis, agrupadas pelo painel de origem.
class _CatalogoPecas extends StatelessWidget {
  const _CatalogoPecas({required this.atual, required this.original});

  final PecaPainel atual;
  final PecaPainel original;

  @override
  Widget build(BuildContext context) {
    final itens = <Object>[];
    EstiloPainel? grupo;
    for (final peca in PecaPainel.catalogo()) {
      if (peca.origem != grupo) {
        grupo = peca.origem;
        itens.add(peca.origem);
      }
      itens.add(peca);
    }
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .85,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Trocar peça',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(original),
                    child: const Text('Voltar à original'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: itens.length,
                itemBuilder: (context, i) {
                  final item = itens[i];
                  if (item is EstiloPainel) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                      child: Text(
                        item.referencia == null
                            ? item.rotulo
                            : '${item.rotulo} (inspirado em ${item.referencia})',
                        style: const TextStyle(
                          color: Color(0xFF7D828C),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    );
                  }
                  final peca = item as PecaPainel;
                  final esta =
                      peca.origem == atual.origem &&
                      peca.indice == atual.indice;
                  return Material(
                    color: esta
                        ? const Color(0xFF151A22)
                        : const Color(0xFF0F1217),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => Navigator.of(context).pop(peca),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 96,
                              height: 64,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: IgnorePointer(
                                  child: PreviaPeca(
                                    peca: peca,
                                    leitura: _GaleriaEstilos._exemplo,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    peca.nome,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Mostra ${peca.sinalOriginal.rotulo.toLowerCase()}',
                                    style: const TextStyle(
                                      color: Color(0xFF7D828C),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (esta)
                              const Icon(
                                Icons.check_circle,
                                color: Color(0xFF28E06A),
                              ),
                          ],
                        ),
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
}
