# Integração de veículo e simulação

## Operação atual

O aplicativo abre com simulação local ativa, sem exigir ESP32. A faixa superior
identifica os dados fictícios e permite desligá-los. O ciclo de 120 segundos
simula aceleração, desaceleração, RPM, aquecimento, bateria e aumento do hodômetro.
Uma amostra é produzida a cada segundo pelo mesmo protocolo JSON utilizado no BLE.

Gravações simuladas usam `source_device = simulation` e resumo explícito. O JSON
original também contém `source: simulation`. Não é permitido trocar a fonte local
durante uma gravação. Pare a gravação antes de alternar ou conectar o ESP32.

O firmware `examples/esp32_can_ble_carnalyzer` também inicia com dados fictícios:
`CARNALYZER_SIMULATION = 1`. Nesse modo, o controlador CAN não é iniciado.
Desligue a simulação local do aplicativo para testar o trajeto ESP32 → BLE → app.

## Camadas do código

- `core/app_colors.dart`: identidade visual.
- `data/local_preferences.dart`: tema e seleção de veículo.
- `data/banco_dados_local.dart`: persistência, migrações e exportação SQLite.
- `presentation/`: telas preservadas como partes da biblioteca principal, mantendo
  compatibilidade com os construtores e imports anteriores.
- `services/telemetry_simulator.dart`: fonte local de dados fictícios.
- `services/ble_line_decoder.dart`: remontagem de mensagens UTF-8 fragmentadas.
- `services/esp32_ble_client.dart`: transporte BLE real.
- `models/vehicle_network_profile.dart`: contrato de decodificação por veículo/rede.
- `services/can_telemetry_decoder.dart`: agregação de sinais de frames diferentes.
- `main.dart`: inicialização, navegação e coordenação das sessões/fontes.

Não foi alterado o schema SQLite (v3). As sessões existentes continuam compatíveis.

## Preparação para SEAR2

O [painel configurável](painel_configuravel.md) usa um catálogo incorporado do DBC
fornecido para decodificar os sinais escolhidos no modo expert e os indicadores
comuns. A camada abaixo permanece como adaptador de compatibilidade da velocidade
das rodas e de pacotes de telemetria completos, preservando a gravação existente.

`Sear2NetworkProfile` decodifica a velocidade das rodas do frame `0x38D` conforme
o DBC fornecido, incluindo a flag de disponibilidade e o valor inválido. O escopo
e a verificação com BLF estão em [Validação ABR_38D](validacao_abr_38d.md).
O perfil não representa uma validação de toda a rede SEAR2. Os demais frames brutos
podem ser capturados e gravados mesmo sem decodificação.

`MappedVehicleNetworkProfile` permite cadastrar funções por CAN ID. Cada função
recebe o frame completo, incluindo formato padrão/estendido, DLC e payload, e
retorna sinais em unidades físicas com estas chaves:

| Chave | Unidade |
|---|---|
| `speedKmh` | km/h |
| `rpm` | rotações/minuto |
| `odometerKm` | km |
| `coolantTempC` | °C |
| `batteryVoltage` | V |

O perfil é passado em `ShellPrincipal(networkProfile: perfilValidado, ...)`.
O agregador entrega os sinais disponíveis, com validade de até cinco segundos,
e é limpo entre conexões. Campos ausentes são identificados em `availableSignals`
e aparecem como **—** na interface. `log_frames` só recebe telemetria completa;
os frames brutos com sinais parciais continuam preservados em `can_frames`.
Sem telemetria válida por cinco segundos, o painel conectado volta a aguardar
dados, em vez de conservar uma leitura antiga como se fosse atual.

Para ampliar o perfil com outros sinais/variantes, fornecer:

1. Modelo, ano, motorização e variante do veículo.
2. Rede/ponto físico da captura e bitrate(s) confirmados.
3. Logs com horário, CAN ID, formato, DLC e bytes; idealmente DBC/documentação.
4. Valores de referência sincronizados (velocidade, RPM etc.) para validar escala,
   offset, ordem dos bytes, multiplexação, contadores e validade dos sinais.

Um log sem referências pode ajudar a investigar, mas não prova o significado dos
sinais. O projeto não implementa importador DBC, diagnóstico UDS/ISO-TP,
autenticação de gateway, comandos de atuadores ou suporte CAN FD.

## Captura física

Para o firmware capturar CAN clássico, definir `CARNALYZER_SIMULATION = 0` e
configurar `CAN_TX_GPIO`, `CAN_RX_GPIO`, `CAN_BITRATE` e o transceiver externo.
O valor inicial de 500 kbit/s é apenas configuração de exemplo.
O modo real utiliza `TWAI_MODE_LISTEN_ONLY` e não transmite requisições CAN.

A recepção roda em tarefa própria e usa fila limitada de 256 frames antes do
envio BLE. O Serial informa perdas nessa fila e contadores de recepção TWAI a cada
cinco segundos. Isso permite observar saturação; não garante captura sem perdas.
JSON sobre BLE pode não acompanhar toda a carga de uma rede veicular.

O ESP32 DevKit V1 clássico e este schema aceitam frames CAN clássicos de até oito
bytes. Uma rede CAN FD exige controlador compatível, protocolo e modelo de dados
adequados; trocar apenas o transceiver não acrescenta CAN FD ao TWAI clássico.
Referência: [Espressif TWAI / ESP32](https://docs.espressif.com/projects/esp-idf/en/v5.4/esp32/api-reference/peripherals/twai.html).

## Verificação

```bash
flutter analyze
flutter test
flutter build web
arduino-cli compile --fqbn esp32:esp32:esp32 examples/esp32_can_ble_carnalyzer
arduino-cli compile --fqbn esp32:esp32:esp32 --build-property build.extra_flags=-DCARNALYZER_SIMULATION=0 examples/esp32_can_ble_carnalyzer
```

Compilação e testes automatizados não substituem validação da ligação elétrica,
do transporte BLE e dos sinais em bancada/veículo.
