# CARNalyzer

Aplicativo de telemetria veicular: lê a rede CAN de um veículo por um módulo
ESP32 (via Bluetooth) e mostra os sinais em tempo real no celular, grava
sessões e exporta os dados para análise. Feito em Flutter, roda no Android e no
navegador, e guarda tudo localmente, sem servidor.

> **Baixar o app (Android):** abra a
> [página de download](https://ederarthur.github.io/CARNalyzer/baixar/) no
> celular, ou pegue o `carnalyzer.apk` na
> [página de versões](https://github.com/EderArthur/CARNalyzer/releases/latest).
> Já tem o app? Ele avisa quando sai uma versão nova e atualiza em **Sobre →
> Verificar atualização**. No iPhone e no computador, use a
> [versão web](https://ederarthur.github.io/CARNalyzer/).

A tela **Telemetria** possui modos **Simples** e **Expert**, com configuração
persistida de cartões. O DBC fornecido está incorporado ao app: no modo expert,
busque sinais e escolha valor numérico, medidor, hodômetro ou gráfico. Veja o
[guia do painel configurável](docs/painel_configuravel.md).

Em **Logs → Abrir ASC / BLF**, abra capturas de outras ferramentas. Em
**Telemetria → Expert → Gráfico**, compare até oito sinais com cursor, zoom,
seleção de canal, cores e escalas independentes. Consulte o
[guia de análise de arquivos e UX](docs/analise_logs_e_ux.md).

O app inicia com um ciclo contínuo de **telemetria simulada**, identificado na
faixa superior e nos logs. A chave nessa faixa desliga a simulação para usar o
ESP32 real. Finalize a gravação antes de trocar a fonte.

Detalhes da organização do código, modos do firmware e preparação do perfil
**SEAR2** estão em [Integração de veículo](docs/integracao_veiculo.md).
O sinal de velocidade das rodas `ABR_38D.VITESSE_VEHICULE_ROUES` (`0x38D`) está
integrado com base no DBC e BLF fornecidos. Consulte a
[validação do sinal](docs/validacao_abr_38d.md) para escopo, fórmula e evidências.
O catálogo incorporado permite selecionar outros sinais compatíveis do DBC no
modo expert. A interpretação do arquivo não substitui a validação dos sinais e
da rede física de cada variante SEAR2.

No modo normal, a gravação só inicia com ESP32 conectado. Durante uma gravação,
use **Frames ao vivo** na faixa superior para acompanhar mensagens, filtrar por
ID/dados e pausar apenas a visualização. A simulação local também gera frames
CAN sintéticos identificados, além dos indicadores de telemetria.

## O que já está implementado

- Tema escuro semelhante ao layout original.
- Tela de Configuração/Veículo.
- Seleção de marca, modelo e ano.
- Estado conectado/desconectado do OBD.
- Tela de Telemetria.
- Indicadores de velocidade e RPM com gauges.
- Hodômetro, temperatura da água e tensão da bateria.
- Área de gravação de logs.
- Tela Sobre com equipe técnica.
- Navegação inferior.
- Layout responsivo para celular e web.
- Banco de dados SQLite local para sessões e frames de telemetria, com CRUD.
- Armazenamento de frames CAN brutos recebidos via ESP32 em cada sessão.
- Conexão BLE multiplataforma (Android e navegador) com o ESP32 DevKit V1.
- Recepção de telemetria JSON enviada pelo ESP32 para os indicadores do app.

## Banco de dados local

O documento de entrega da Sprint está em
[`docs/projeto_banco_de_dados.pdf`](docs/projeto_banco_de_dados.pdf).

O histórico de sessões é armazenado em SQLite local. Android e iOS usam
`sqflite`; Windows, Linux e macOS usam `sqflite_common_ffi`; no navegador, o
banco é executado via WebAssembly e persistido no IndexedDB por
`sqflite_common_ffi_web`. Tema e veículo selecionado continuam em
`SharedPreferences`, pois são preferências simples da interface.

Este repositório configura atualmente os destinos Android e Web. Os destinos
desktop ainda precisam do respectivo runner Flutter e da toolchain nativa
(Visual Studio com C++ no Windows).

O schema atual é a versão 3. A tabela `logs` guarda uma sessão, `log_frames`
guarda amostras da telemetria decodificada e `can_frames` guarda frames CAN
brutos. Ambas as tabelas de frames se relacionam com `logs` por `log_id`:

| Tabela | Campos principais |
| --- | --- |
| `logs` | `id`, `vehicle`, `duration_seconds`, `timestamp`, `summary`, `status`, `source_device` |
| `log_frames` | `id`, `log_id`, `captured_at`, `speed_kmh`, `rpm`, `odometer_km`, `coolant_temp_c`, `battery_voltage`, `raw_payload` |
| `can_frames` | `id`, `log_id`, `captured_at`, `can_id`, `extended`, `remote_request`, `dlc`, `data_hex`, `device_timestamp_ms`, `raw_payload` |

Ao iniciar uma gravação, o app cria uma sessão com status `recording`. Cada
pacote JSON de telemetria válido ou frame CAN recebido do ESP32 durante a
gravação é persistido com horário UTC e payload original. Ao parar, a sessão é
finalizada com duração e resumo. Se o app for fechado antes, a sessão é marcada
`interrupted` na próxima inicialização. Registros antigos são preservados pela
migração automática do schema v1/v2 para v3; os históricos que estavam no
`SharedPreferences` também são importados.

A tela **Logs** abre a sessão e mostra os frames de telemetria e frames CAN em
tabelas separadas. Para consultar os dados com SQL em uma cópia do arquivo
SQLite:

```sql
SELECT id, vehicle, timestamp, duration_seconds, status, source_device, summary
FROM logs
ORDER BY id DESC;
```

```sql
SELECT f.captured_at, l.vehicle, f.speed_kmh, f.rpm, f.odometer_km,
       f.coolant_temp_c, f.battery_voltage, f.raw_payload
FROM log_frames AS f
JOIN logs AS l ON l.id = f.log_id
WHERE l.id = 1
ORDER BY f.captured_at;
```

Consulta dos frames CAN recebidos em uma sessão:

```sql
SELECT captured_at, printf('0x%X', can_id) AS can_id, extended,
       remote_request, dlc, data_hex, device_timestamp_ms, raw_payload
FROM can_frames
WHERE log_id = 1
ORDER BY captured_at;
```

No Android, o arquivo é `carnalyzer.db` na pasta privada de bancos de dados
do app (`data/data/com.example.carnalyzer/databases/`). Copie-o pelo Device
Explorer do Android Studio e abra a cópia com DB Browser for SQLite. No Web, o
SQLite continua persistido no IndexedDB; use **Baixar banco SQLite (.db)** na
tela **Logs** para baixar uma cópia e abri-la no DB Browser for SQLite.

### Exportar logs em formatos legíveis

Em **Logs → Visualizar → Exportar**, cada sessão pode ser salva como:

| Formato | Uso |
| --- | --- |
| Excel (.xlsx) | Planilha formatada com abas de resumo, telemetria e frames CAN |
| PDF | Relatório com resumo, estatísticas, gráficos de velocidade e RPM, IDs CAN mais frequentes e amostra das leituras |
| CSV telemetria | Planilha (separador `;`, vírgula decimal, UTF-8) que abre direto no Excel |
| CSV CAN | Frames CAN com ID, tipo, DLC e bytes separados |
| ASC (Vector) | Texto compatível com CANalyzer/CANoe e com **Abrir ASC / BLF** do próprio app |
| JSON | Cópia fiel dos registros do banco |

Para um relatório de vários logs, use **Selecionar**, marque as sessões (ou
todas) e toque em **Gerar PDF**. Com exatamente duas sessões marcadas,
**Comparar** sobrepõe as duas no mesmo gráfico e mostra as diferenças. Na Web o arquivo é baixado; no
Android e no desktop abre a janela de salvar.

Para reconstruir os arquivos de suporte do SQLite Web após atualizar os
pacotes:

```bash
dart run sqflite_common_ffi_web:setup
```

O comando atualiza `web/sqlite3.wasm` e `web/sqflite_sw.js`.

Testes do repositório:

```bash
flutter test test/banco_dados_local_test.dart
```

## Monetização (piloto)

No Android, as telas Logs e Sobre mostram um banner de teste do AdMob, nunca
durante uma gravação. Os planos Pro e Kit aparecem só como proposta, sem
cobrança. Veja o [guia da monetização](docs/monetizacao.md), com as regras do
banner e como medir eCPM, conversão do teste e ARPU.

## Executar

```bash
flutter pub get
flutter run -d chrome
```

Para executar em um dispositivo Android conectado:

```bash
flutter devices
flutter run -d <device-id>
```

## Conexão BLE com ESP32

O app usa BLE GATT com um serviço no formato UART, compatível com Android e
Web Bluetooth. Um firmware inicial para ESP32 DevKit V1 está em
[`examples/esp32_can_ble_carnalyzer/esp32_can_ble_carnalyzer.ino`](examples/esp32_can_ble_carnalyzer/esp32_can_ble_carnalyzer.ino).

Abra essa pasta no Arduino IDE como sketch, selecione a placa ESP32 Dev Module
e configure no início do arquivo `CAN_TX_GPIO`, `CAN_RX_GPIO` e `CAN_BITRATE`
de acordo com o seu módulo e rede. O ESP32 precisa de um transceiver CAN físico
entre seus pinos TWAI e CAN_H/CAN_L; o controlador integrado do DevKit não se
liga diretamente ao barramento do veículo.

O sketch inicia em simulação (`CARNALYZER_SIMULATION = 1`), sem ativar o CAN.
Para captura física, configure `CARNALYZER_SIMULATION = 0`: o TWAI opera em modo
`LISTEN_ONLY`, captura frames em tarefa própria e os entrega por uma fila limitada
ao `loop()`, que imprime ID, tipo, RTR, DLC e bytes no Serial Monitor. Quando o app
está conectado, envia cada frame como JSON pela característica BLE existente;
o app recompõe as notificações fragmentadas, associa o frame à gravação ativa
e o salva em `can_frames`. A tela **Logs > Visualizar** exibe ID, tipo, RTR,
DLC, bytes e horário.

Cada linha JSON usa `type: "can_frame"`, `timestampMs`, `id`, `extended`,
`rtr`, `dlc` e `data` (bytes em hexadecimal). `timestampMs` é o contador de
milissegundos desde o boot do ESP32; `captured_at` no app é o horário UTC de
recepção. O frame só é persistido no banco enquanto uma gravação estiver
ativa no app.

O modo somente escuta evita que este sketch transmita mensagens CAN ao veículo.
Os pinos indicados são apenas valores iniciais configuráveis, e o bitrate
padrão de 500 kbit/s deve ser ajustado à rede CAN que será monitorada. A
serialização JSON e o envio BLE são uma estrutura inicial de demonstração; em
barramentos com alta taxa de frames, pode ser necessário filtrar IDs ou
implementar uma transmissão binária/agrupada para evitar perda por limite de
throughput BLE.

Android solicita as permissões BLE em tempo de execução. No navegador, use
Chrome ou outro navegador com Web Bluetooth em contexto seguro (por exemplo,
`localhost`); o navegador abrirá seu seletor de dispositivos. A conexão física
depende de Bluetooth disponível e do firmware instalado no ESP32.

Esta etapa implementa descoberta, conexão, notificações e envio de comandos
pela característica BLE. A leitura de frames CAN reais, os gráficos de sessão e
a leitura de DTCs já estão implementados (os DTCs, por ora, na simulação; no
veículo real dependem de um envio controlado no firmware). A escrita de sinais
na rede permanece como evolução futura.

As telas estão em `lib/presentation`, o tema em `lib/core`, as preferências e o
SQLite em `lib/data`, os contratos em `lib/models` e os serviços de transporte,
simulação e interpretação em `lib/services`. A coordenação permanece em `main.dart`.

### Conexão pelo cabo USB (Android)

Além do Bluetooth, o app Android conecta ao ESP32 pelo cabo USB, com um cabo
ou adaptador OTG. Em **Veículo**, toque em **Conectar via cabo USB** e permita
o acesso ao USB quando o Android pedir. O firmware
`examples/esp32_can_ble_carnalyzer` manda pela serial as mesmas linhas JSON do
Bluetooth, a **921600 bit/s**; o app ignora as linhas de texto que não são
JSON. Para ver também uma linha legível de cada frame no monitor serial,
compile com `CARNALYZER_SERIAL_DEBUG` igual a 1.
