# Velocidade das rodas — validação com DBC e BLF fornecidos

## Fontes

- DBC: `SC_W2_MASTER_VEHICLE_MHEV_T3_v9.0.dbc`.
  SHA-256: `E7C5B2D82C781FDFB2B8D68147E525F9461877BD0F25003832D4D6296804DF12`.
- Captura: `Prova_Rolos_YCR0474.blf`.
  SHA-256: `2C2E6B441E7D7309CBF057DFB610786ECB84DC0EBCF6B58BA0B56438D70C7BAB`.
- Verificação independente: `python-can 4.6.1` para leitura do BLF e
  `cantools 45.1.2` para decodificação do DBC (`strict=False`).

Os arquivos originais foram lidos localmente e permanecem nos caminhos fornecidos.
O repositório contém apenas um pequeno recorte de referência para testes em
`test/fixtures/abr_38d_reference.json`.

## Sinal integrado

| Propriedade | Valor do DBC |
|---|---|
| Mensagem | `ABR_38D` |
| CAN ID | `909` / `0x38D`, padrão de 11 bits |
| DLC | 8 |
| Sinal | `VITESSE_VEHICULE_ROUES` |
| Layout | `7\|16@0+`: Motorola/big-endian, sem sinal |
| Conversão | `((byte[0] << 8) + byte[1]) × 0,01 km/h` |
| Valor inválido | `0xFFFF` |
| Disponibilidade | `VVH_INDISP`, `51\|2@0+`, valor 1 = disponível |

Os valores 0, 2 e 3 de `VVH_INDISP` não indicam uma velocidade utilizável.
O decodificador invalida a leitura anterior imediatamente nesses casos.
Frames estendidos, RTR, com outro ID ou tamanho incompatível não são decodificados.

## Resultado da captura

- 2.792.488 mensagens lidas; duração aproximada de 665,729 segundos.
- Todas as mensagens da captura foram reportadas como CAN clássico. As 33.288
  mensagens alvo são frames padrão, DLC 8, com oito bytes, sem RTR ou flag de erro.
- 33.288 mensagens `0x38D`: 16.644 em cada um dos canais 0 e 1 reportados pelo
  `python-can`. A numeração do software de captura pode usar outra base.
- Todas essas mensagens apresentaram `VVH_INDISP = 1` e velocidade válida.
- Faixa observada no arquivo inteiro: 0 a 146,70 km/h.
- Exemplo a 352,008224 segundos: `14D834D7A4C21500` → **53,36 km/h**.
- Dezesseis amostras entre 350 e 408 segundos foram preservadas com os resultados
  independentes do `cantools`; os testes Dart conferem todas elas.

Os canais não foram mesclados para inferir uma rede física específica. O firmware
ESP32 continua monitorando o único barramento configurado em seus pinos/bitrate.

## Comportamento no aplicativo

No modo normal, a gravação exige conexão BLE com o ESP32. O frame bruto é salvo
em `can_frames`, e a velocidade decodificada alimenta o painel mesmo sem os outros
sinais. Os demais indicadores usam os mapeamentos descritos no
[painel configurável](painel_configuravel.md) e ficam como **—** enquanto não
chegam dados válidos para eles. Não são salvos zeros fictícios em `log_frames`:
essa tabela continua reservada a pacotes completos. O payload bruto preserva a
velocidade parcial para consultas/decodificação posteriores.

Durante a gravação, **Frames ao vivo** abre uma lista com horário de recepção,
CAN ID, formato, DLC, bytes e velocidade quando conhecida. Há filtro e pausa da
visualização. O banco continua recebendo os frames durante essa pausa.
A prévia mantém os últimos 200 eventos e limita as atualizações da interface a
dez por segundo; esse limite não é um filtro da gravação SQLite.

A simulação local produz telemetria completa e frames `0x38D` sintéticos,
identificados como simulação. Esses frames servem apenas ao teste do aplicativo,
não representam uma reprodução do BLF nem são transmitidos ao barramento veicular.

Esta validação cobre o campo de velocidade e sua flag de disponibilidade no DBC
fornecido. Não valida checksum/contador da mensagem, outros sinais, outras variantes
SEAR2 ou a ligação física de um veículo ao ESP32.
