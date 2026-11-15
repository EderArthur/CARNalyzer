# Painel configurável e DBC incorporado

Na tela **Telemetria**, escolha **Simples** ou **Expert**. Cada modo mantém sua
própria configuração, salva localmente junto às preferências do aplicativo.
As leituras e os gráficos são ao vivo; seus valores não são restaurados como
medições atuais quando o app é reaberto.

## Uso

1. Em **Simples**, o app começa com velocidade, RPM, hodômetro, temperatura da água
   e tensão de alimentação. Use **Adicionar** para criar outro cartão desses indicadores.
2. Em **Expert**, use **Adicionar** para buscar um sinal por nome, mensagem, unidade
   ou CAN ID, por exemplo `VITESSE_VEHICULE_ROUES` ou `0x38D`.
3. Escolha **Valor numérico**, **Medidor**, **Hodômetro** ou **Gráfico**. Ajuste o
   título, as casas decimais e os limites da escala; toque em **Salvar**.
4. No menu de cada cartão, use **Editar**, **Mover para cima/baixo** ou **Remover**.
   O menu superior permite restaurar apenas o painel do modo atual.

Há um limite de 12 cartões por modo. É possível mostrar o mesmo sinal em cartões
diferentes, por exemplo um valor numérico e um gráfico. O hodômetro apresenta a
leitura absoluta na unidade original do sinal, sem integrar velocidade, converter
unidades ou criar uma distância acumulada artificial.

Os gráficos guardam até 120 amostras por sinal selecionado, com intervalo mínimo
de 500 ms. A prévia não substitui o log SQLite. Escolher, mover ou remover cartões
não filtra os frames brutos gravados nem altera as regras de conexão e gravação.

## DBC e interpretação

O DBC fornecido foi incorporado em `assets/dbc/vehicle.dbc`, sem alterar seus bytes
originais. Como o original utiliza codificação de texto legada, a aplicação usa
um catálogo UTF-8 derivado em `assets/dbc/vehicle.catalog.json`, com o nome e o
SHA-256 do arquivo de origem. São **181 mensagens e 1.123 sinais**.

O decodificador considera CAN ID e formato padrão/estendido, posição e tamanho dos
bits, Motorola/big-endian e Intel/little-endian, sinal numérico, fator, offset,
limites, enumerações e multiplexação. Valores marcados como inválidos no catálogo,
fora dos limites físicos ou sem atualização por cinco segundos aparecem como
**—**. Para a velocidade das rodas, a flag `VVH_INDISP` também é considerada.

O catálogo inclui campos de diagnóstico de 64 bits. Campos inteiros acima de 53
bits aparecem na busca, mas não podem gerar cartões: isso evita apresentá-los como
números aproximados no navegador. Sinais float DBC e mensagens com mais de oito
bytes também ficam indisponíveis nesta versão. O DBC fornecido não contém sinais
float; o transporte ESP32 permanece CAN clássico. Não há importação de outro DBC
pela interface nesta etapa.

Quando um frame multiplexado transporta outro grupo, a última leitura válida do
sinal permanece até expirar; os bits de um grupo inativo não são interpretados.
O decodificador não acrescenta validação genérica de checksum, autenticação de
mensagens ou critérios de qualidade específicos que não estejam modelados.

## Indicadores simples

| Indicador | Sinal DBC no modo normal |
|---|---|
| Velocidade | `ABR_38D.VITESSE_VEHICULE_ROUES` / `0x38D` |
| RPM | `ECM_208.REGIME_MOTEUR` / `0x208` |
| Hodômetro | `V2_BCM_552.KILOMETRAGE` / `0x552` |
| Temperatura da água | `ECM_488.TEMP_EAU_MOT` / `0x488` |
| Tensão | `ABR_50D.TENSION_BATTERIE_UCFREIN` / `0x50D` |

A tensão corresponde à medição de alimentação na ECU de freio, conforme o DBC;
não é uma medição adicional feita pelo aplicativo nos terminais da bateria.
Uma conexão não garante que todos os IDs estejam presentes no barramento escolhido.

No modo de simulação, os cartões simples usam a telemetria fictícia do app e os
cartões expert recebem valores fictícios dentro da faixa do sinal, identificados
como **SIMULAÇÃO**. O frame sintético `0x38D` também percorre o decodificador. Não
se trata de reprodução do BLF nem de transmissão desses sinais ao veículo.

## Atualização do DBC pelo desenvolvedor

Com Python e `cantools 45.1.2` instalados:

```bash
python tools/build_dbc_catalog.py assets/dbc/vehicle.dbc assets/dbc/vehicle.catalog.json
flutter test
flutter build apk
```

Trocar o DBC requer atualizar o original e regenerar o catálogo antes da compilação.
As chaves dos cartões usam ID, formato e nome do sinal; configurações incompatíveis
com um catálogo novo são descartadas na restauração.

## Verificação

Além dos testes de conexão/gravação, há testes de catálogo, persistência dos dois
modos, configuração inválida, expiração, limites de memória, chegada de frames
durante carregamento do DBC e criação/edição/remoção de um gráfico em tela móvel.
Um recorte do BLF cobre 117 tipos de mensagem e 918 campos numéricos ativos de
referência, decodificados independentemente por `cantools`; valores utilizáveis
são comparados aos resultados Dart. Isso verifica a interpretação do arquivo,
sem substituir a validação da ligação física e dos sinais no veículo.
