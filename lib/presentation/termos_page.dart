part of '../main.dart';

const dataTermosUso = '14/12/2026';

/// Seções dos termos de uso exibidos a partir da tela Sobre.
const secoesTermosUso = <(String, String)>[
  (
    '1. Aceitação',
    'Ao instalar ou usar o CARNalyzer, você concorda com estes termos. '
        'Se não concordar, não use o aplicativo.',
  ),
  (
    '2. O que é o CARNalyzer',
    'O CARNalyzer é uma ferramenta de apoio a testes e estudos de telemetria '
        'veicular. Ele recebe dados da rede CAN por um módulo ESP32 via '
        'Bluetooth, mostra os valores em tempo real e grava sessões para '
        'análise. O projeto nasceu como trabalho acadêmico e está em '
        'desenvolvimento contínuo.',
  ),
  (
    '3. Uso seguro',
    'Não manuseie o celular enquanto dirige. Durante testes com o veículo em '
        'movimento, o aplicativo deve ser operado por um passageiro ou com o '
        'veículo parado. Faça testes apenas em locais seguros e permitidos, '
        'respeitando as leis de trânsito.',
  ),
  (
    '4. Conexão com o veículo',
    'Conecte o módulo apenas a veículos que você tem autorização para usar. '
        'A instalação do módulo é de responsabilidade de quem a realiza. Na '
        'versão atual, o ESP32 funciona em modo somente escuta e não envia '
        'mensagens para a rede do veículo.',
  ),
  (
    '5. Dados e privacidade',
    'As sessões gravadas ficam salvas apenas no seu aparelho, em um banco '
        'SQLite local. O aplicativo não envia suas sessões, logs, arquivos '
        'ou dados do veículo para servidores. O acesso à internet é usado '
        'para verificar e baixar novas versões no GitHub e, no Android, para '
        'os anúncios descritos abaixo. Os arquivos exportados (PDF, Excel, '
        'CSV, ASC e JSON) ficam sob sua responsabilidade.',
  ),
  (
    '6. Anúncios',
    'No aplicativo Android, as telas Logs e Sobre mostram um banner do '
        'Google AdMob. Nesta fase piloto, o banner usa apenas anúncios de '
        'teste do Google. Ele não aparece na Telemetria, no Modo Painel, na '
        'tela Veículo, na comparação de sessões, nos termos nem durante uma '
        'gravação, e a versão web não tem anúncios. Para mostrar o banner, o '
        'SDK do Google coleta dados do aparelho, como o identificador de '
        'publicidade, o endereço IP e informações de uso dos anúncios, '
        'conforme a política de privacidade do Google. Quando a lei exige, o '
        'app pede seu consentimento antes do primeiro anúncio, e você pode '
        'rever essa escolha em Sobre, na seção Planos. O identificador de '
        'publicidade pode ser redefinido ou desativado nas configurações do '
        'Android.',
  ),
  (
    '7. Precisão das informações',
    'Os valores são decodificados a partir do arquivo DBC do veículo e podem '
        'conter diferenças em relação aos instrumentos originais, '
        'principalmente em variantes ainda não validadas. O aplicativo não '
        'substitui equipamentos oficiais de diagnóstico nem a avaliação de um '
        'profissional. Os dados do modo de simulação são fictícios.',
  ),
  (
    '8. Limitação de responsabilidade',
    'O CARNalyzer é fornecido no estado em que se encontra, sem garantias de '
        'funcionamento contínuo ou livre de erros. A equipe não se '
        'responsabiliza por danos ao veículo, ao aparelho ou a terceiros '
        'decorrentes do uso inadequado do aplicativo ou do módulo.',
  ),
  (
    '9. Marcas',
    'Nomes de fabricantes, modelos de veículos e ferramentas citados no '
        'aplicativo pertencem aos seus respectivos donos e são usados apenas '
        'para identificação.',
  ),
  (
    '10. Alterações',
    'Estes termos podem ser atualizados junto com novas versões do '
        'aplicativo. A data da última atualização aparece no topo desta '
        'página.',
  ),
  (
    '11. Contato',
    'Dúvidas, sugestões e problemas podem ser enviados pelo repositório do '
        'projeto no GitHub: github.com/EderArthur/CARNalyzer.',
  ),
];

class PaginaTermos extends StatelessWidget {
  const PaginaTermos({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Termos de uso')),
      // SafeArea evita que a barra de navegação do Android cubra o fim do texto.
      body: SafeArea(
        top: false,
        child: ConteudoPagina(
          barraSempreVisivel: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Última atualização: $dataTermosUso',
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
              ),
              const SizedBox(height: 16),
              for (final (titulo, texto) in secoesTermosUso) ...[
                Text(
                  titulo,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  texto,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class CartaoTermos extends StatelessWidget {
  const CartaoTermos({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return CartaoInformativo(
      padding: EdgeInsets.zero,
      // Material próprio para o efeito de toque aparecer sobre o fundo do cartão.
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(13),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: const Icon(
            Icons.description_outlined,
            color: CoresAplicacao.orange,
          ),
          title: Text(
            'Termos de uso',
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Text(
            'Segurança, privacidade e responsabilidades',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const PaginaTermos())),
        ),
      ),
    );
  }
}

enum RespostaTermos { leu, naoLeu, recusou }

/*
Pedido de aceite mostrado na primeira abertura e sempre que os termos
mudarem de data.
*/
Future<RespostaTermos> mostrarAceiteTermos(BuildContext context) async {
  final resposta = await showDialog<RespostaTermos>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const _DialogoAceiteTermos(),
  );
  return resposta ?? RespostaTermos.recusou;
}

class _DialogoAceiteTermos extends StatelessWidget {
  const _DialogoAceiteTermos();

  static const _resumo = [
    'Nada de mexer no celular dirigindo. Quem usa o app é o passageiro, ou o carro fica parado.',
    'Conecte o módulo só em carro que você tem autorização para usar.',
    'Suas sessões ficam salvas só no seu aparelho.',
    'No Android, Logs e Sobre mostram um banner de teste do Google, nunca durante uma gravação.',
    'É um projeto acadêmico em evolução: confira os dados antes de decidir qualquer coisa com base neles.',
  ];

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    void responder(RespostaTermos r) => Navigator.of(context).pop(r);
    return PopScope(
      canPop: false,
      child: AlertDialog(
        icon: const Icon(Icons.handshake_outlined),
        title: const Text('Antes de começar'),
        content: _RolagemComBarra(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Para usar o CARNalyzer, você precisa concordar com os termos de uso. Os pontos principais:',
              ),
              const SizedBox(height: 12),
              for (final item in _resumo)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  '),
                      Expanded(child: Text(item)),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                'Termos atualizados em $dataTermosUso.',
                style: tema.textTheme.bodySmall,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PaginaTermos(),
                    ),
                  ),
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Ler os termos completos'),
                ),
              ),
            ],
          ),
        ),
        actionsOverflowDirection: VerticalDirection.up,
        actionsOverflowButtonSpacing: 4,
        actions: [
          TextButton(
            onPressed: () => responder(RespostaTermos.recusou),
            child: const Text('Não concordo'),
          ),
          TextButton(
            onPressed: () => responder(RespostaTermos.naoLeu),
            child: const Text('Não li, mas concordo'),
          ),
          FilledButton(
            onPressed: () => responder(RespostaTermos.leu),
            child: const Text('Li e concordo'),
          ),
        ],
      ),
    );
  }
}

/*
Rolagem com a barra sempre visível. Em telas mais baixas o resumo dos
termos não cabe inteiro, e sem a barra não dá para perceber que continua.
*/
class _RolagemComBarra extends StatefulWidget {
  const _RolagemComBarra({required this.child});

  final Widget child;

  @override
  State<_RolagemComBarra> createState() => _RolagemComBarraState();
}

class _RolagemComBarraState extends State<_RolagemComBarra> {
  final _rolagem = ScrollController();

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _rolagem,
    thumbVisibility: true,
    child: SingleChildScrollView(
      controller: _rolagem,
      padding: const EdgeInsets.only(right: 10),
      child: widget.child,
    ),
  );
}
