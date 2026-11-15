# Abrir logs externos e comparar sinais

## Abrir um arquivo

1. Vá a **Logs → Abrir ASC / BLF** e selecione o arquivo do dispositivo.
2. A leitura mostra progresso e permite cancelar. Se o arquivo for inválido ou a
   abertura for cancelada, o arquivo anteriormente aberto continua disponível.
3. O app abre **Telemetria → Expert → Gráfico** com o arquivo como fonte.
4. Escolha o **canal CAN**. Os canais permanecem separados; não são mesclados.
5. Use **Adicionar sinal**. A busca permite filtrar por nome, mensagem, unidade ou
   CAN ID e, por padrão, limita a lista aos IDs de dados presentes no canal atual.

Também há um botão de pasta no gráfico para abrir outro arquivo. Em **Logs**, a
opção **Ver frames** abre a lista virtualizada da captura completa. O filtro de
ID é hexadecimal e pode ser aplicado pelo botão de busca ou pelo teclado.

A abertura é local, em Dart, sem conversão por servidor ou instalação de Python.
O arquivo original não é modificado. A captura aberta fica em memória até ser
fechada, substituída ou até o aplicativo encerrar; ela não é copiada automaticamente
para o histórico SQLite. A configuração dos sinais/cores do gráfico fica salva.

## Gráfico expert

O espaço de análise usa fundo escuro, grade, eixo de tempo compartilhado, curvas
coloridas e legenda com valores na posição do cursor. A legenda/cursor segue a
[referência de interação da Vector](https://support.vector.com/kb?id=kb_article_view&sysparm_article=KB0011487),
com uma implementação própria para este aplicativo.

- **Até oito sinais** sobrepostos, com cores configuráveis e visibilidade individual.
- Toque na legenda para selecionar o sinal cujo eixo Y aparece à esquerda.
- Os sinais têm escalas individuais para comparar unidades diferentes. A amplitude
  visual de RPM e km/h, por exemplo, não deve ser comparada diretamente.
- **Auto Y**, escala do DBC ou escala manual por curva.
- Zoom por botões ou pinça; deslocamento por setas ou pelo modo **Mover**.
- Seletor do intervalo visível e botão para ajustar todo o período.
- Toque/arraste ou use o slider para posicionar o cursor.
- Em arquivos, há reprodução do cursor em **1x, 5x e 10x**.
- Em dados ao vivo, **Pausar tela** congela a visualização e **Retomar ao vivo**
  volta à janela recente. A aquisição e a gravação continuam independentes.

Ao trocar de canal, o intervalo temporal é mantido para facilitar comparação.
Ao alternar entre arquivo e dados ao vivo, o arquivo mantém sua janela/cursor
enquanto estiver aberto. No computador, o gráfico utiliza a largura disponível;
no celular, os controles se reorganizam em linhas e há gestos de toque.

Nos arquivos, o cursor consulta os frames originais do canal escolhido, procurando
a última leitura válida ou inválida anterior ao tempo solicitado, com idade
máxima de cinco segundos. Os valores numéricos do cursor não são extraídos da
curva reduzida para desenho. Valores inválidos e lacunas não são unidos como se
fossem medições contínuas; sinais enumerados são desenhados em degraus.

A curva é reduzida por faixas de tempo, preservando primeiro/último valor,
mínimos, máximos e um marcador de invalidade por faixa. Ao ampliar, a janela é
recalculada a partir dos frames originais. Amostras nas bordas são consideradas
para que um zoom entre duas medições não apague a curva.

## Formatos e limites desta versão

- **ASC Vector ASCII**: base hexadecimal/decimal, tempos absolutos ou incrementais,
  IDs padrão/estendidos, dados, RTR e eventos de erro reconhecidos.
- **BLF Vector**: contêineres sem compressão ou zlib, cabeçalhos de objeto v1/v2,
  mensagens CAN tipos 1/86, erro tipo 73 e registros FD tipos 100/101.
- Registros FD são preservados na lista; o DBC clássico atual não os interpreta
  nas curvas. Isso não acrescenta CAN FD ao hardware ESP32 clássico.
- Outros tipos de objeto/evento são contabilizados como ignorados. Compressões
  desconhecidas, objetos incompletos e arquivos truncados geram erro explícito.
- Até **150 MB**, **3 milhões de frames**, **128 canais** e **10 mil IDs**,
  sujeito ao limite estimado de memória. Capturas maiores precisam ser divididas.
- A indexação usa blocos de arrays tipados; a lista de frames é virtualizada.
  Descompressão tem limite por contêiner, e leitura/indexação cedem execução à UI
  para permitir progresso, navegação e cancelamento.

**Arquivo** e **Ao vivo / simulação** são fontes distintas do gráfico. Abrir,
reproduzir ou fechar um arquivo não o injeta nos sensores e não cria uma gravação
de telemetria ao vivo. As regras existentes de conexão com ESP32 permanecem.

## Cenários de UX verificados

| Intenção ou dificuldade | Tratamento e verificação |
|---|---|
| Encontrar um sinal entre mais de mil entradas | Busca por nome/ID/unidade, filtro de compatibilidade e de IDs presentes |
| Comparar redes com o mesmo CAN ID | Seleção explícita de canal e manutenção do intervalo ao trocar |
| Ler um valor exato ao ampliar uma curva | Cursor consulta o log original; teste de zoom entre amostras |
| Comparar velocidade e RPM | Escalas independentes, eixo do sinal ativo e legenda de unidades |
| Abrir um arquivo errado ou incompleto | Erro explicativo; captura anterior preservada |
| Desistir de um arquivo grande | Cancelamento entre blocos sem substituir a captura anterior |
| Analisar um arquivo enquanto há dados ao vivo | Fontes isoladas, sem sobrescrever sensores/gravação |
| Filtrar muitos frames no celular | Lista virtualizada, pesquisa explícita, limpar filtro e processamento cooperativo |
| Remover um cartão sem querer | Ação **Desfazer** na confirmação da remoção |
| Configurar um valor simples sem precisar de escala | Campos de escala aparecem apenas para medidor/gráfico |
| Usar o gráfico em tela pequena | Teste de interação em 390 × 844 com zoom, cursor, canal, visibilidade e fonte |

## Evidências e testes

O BLF fornecido foi aberto integralmente: **2.792.488 frames**, aproximadamente
**665,73 segundos**, com CAN 1 e CAN 2 para os dados e cinco eventos de erro no
CAN 3. A leitura do cursor em **352,01 s** confirmou **53,36 km/h** para o sinal de
velocidade das rodas no CAN 1.

Os fixtures pequenos ASC/BLF foram produzidos independentemente com `python-can`
a partir de 600 mensagens da captura fornecida e incluem objetos que atravessam
contêineres. Há testes de arquivo sem compressão, cabeçalho v2, FD, RTR, arquivo
corrompido, cancelamento, canais, cursor e interfaces móveis.

```powershell
flutter analyze
flutter test
# Opcional: repetir a validação com o BLF completo fora do repositório.
$env:CARNALYZER_BLF_TEST = 'caminho/Prova_Rolos_YCR0474.blf'
flutter test test/log_file_parser_test.dart
```

O teste do BLF completo é ativado pela variável de ambiente; os demais usam apenas
fixtures do repositório. O arquivo completo não foi copiado para o projeto.
