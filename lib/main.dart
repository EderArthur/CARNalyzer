import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr/qr.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ble/universal_ble.dart';
import 'package:usb_serial/usb_serial.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/banco_dados_local.dart';
import 'data/local_preferences.dart';
import 'core/app_colors.dart';
import 'core/app_theme.dart';
export 'data/local_preferences.dart';
export 'core/app_colors.dart';
export 'core/app_theme.dart';
import 'services/file_export.dart';
import 'services/atualizacao_app.dart';
import 'services/plataforma_web.dart';
import 'services/log_export.dart';
import 'services/mensagens_erro.dart';
import 'services/log_report_pdf.dart';
import 'services/log_excel.dart';
import 'models/esp32_telemetry.dart';
import 'models/limites_alerta.dart';
import 'models/codigo_falha.dart';
import 'models/entrada_log.dart';
import 'models/frame_can.dart';
import 'models/frame_telemetria.dart';
import 'services/esp32_ble_client.dart';
import 'services/esp32_usb_client.dart';
import 'services/diagnostico_conexao.dart';
import 'services/telemetry_simulator.dart';
import 'services/ble_line_decoder.dart';
import 'models/vehicle_network_profile.dart';
import 'services/can_telemetry_decoder.dart';
import 'services/live_frame_buffer.dart';
import 'services/aviso_versao.dart';
import 'services/verificacao_fundo.dart';
import 'services/atualizador.dart';
import 'services/recursos.dart';
import 'services/anuncios_config.dart';
import 'presentation/anuncios/banner_piloto.dart';
import 'presentation/live_frames_panel.dart';
import 'presentation/painel_customizado.dart';
import 'presentation/painel_veiculo.dart';
import 'models/dashboard_config.dart';
import 'services/dashboard_controller.dart';
import 'services/log_analysis_controller.dart';
import 'presentation/log_import_panel.dart';

part 'presentation/vehicle_page.dart';
part 'presentation/telemetry_page.dart';
part 'presentation/logs_page.dart';
part 'presentation/about_page.dart';
part 'presentation/configurable_dashboard.dart';
part 'presentation/signal_graph_view.dart';
part 'presentation/shared_widgets.dart';
part 'presentation/home_menu.dart';
part 'presentation/compare_page.dart';
part 'presentation/termos_page.dart';
part 'presentation/modo_direcao.dart';
part 'presentation/montador_painel.dart';

void main() {
  runApp(const AplicativoCARNalyzer());
}

class AplicativoCARNalyzer extends StatefulWidget {
  const AplicativoCARNalyzer({super.key});

  @override
  State<AplicativoCARNalyzer> createState() => _AplicativoCARNalyzerState();
}

class _AplicativoCARNalyzerState extends State<AplicativoCARNalyzer> {
  bool isDarkMode = true;
  bool _entrou = false;
  bool _isLoadingPreferences = true;
  String? _initializationError;
  PersistenciaLocal? _persistencia;
  BancoDadosLocal? _bancoDados;
  List<EntradaLog> _logsIniciais = [];

  @override
  void dispose() {
    final database = _bancoDados;
    if (database != null) unawaited(database.fechar());
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_carregarPreferencias());
  }

  Future<void> _carregarPreferencias() async {
    setState(() {
      _isLoadingPreferences = true;
      _initializationError = null;
    });
    BancoDadosLocal? database;
    try {
      final preferences = await SharedPreferences.getInstance();
      database = await BancoDadosLocal.abrir();
      const legacyLogsKey = 'carnalyzer.logs';
      final legacyLogs = preferences.getString(legacyLogsKey);
      await database.importarLogsLegados(legacyLogs);
      await database.marcarGravacoesInterrompidas();
      if (legacyLogs != null && !await preferences.remove(legacyLogsKey)) {
        throw const FormatException(
          'O histórico antigo não pôde ser removido.',
        );
      }
      final logs = await database.listarLogs();
      if (!mounted) {
        await database.fechar();
        return;
      }
      final persistence = PersistenciaLocal(preferences);
      setState(() {
        _persistencia = persistence;
        _bancoDados = database;
        _logsIniciais = logs;
        isDarkMode = persistence.temaEscuro;
        _isLoadingPreferences = false;
      });
    } on Exception catch (error, stackTrace) {
      debugPrint(
        'Não foi possível inicializar a persistência local: $error\n$stackTrace',
      );
      if (database != null) await database.fechar();
      if (!mounted) return;
      setState(() {
        _initializationError = error.toString();
        _isLoadingPreferences = false;
      });
    }
  }

  void _atualizarTema(bool value) {
    setState(() => isDarkMode = value);
    final persistence = _persistencia;
    if (persistence != null) {
      unawaited(persistence.salvarTema(value));
    }
  }

  ThemeData _buildTheme() => TemaAplicacao.construir(escuro: isDarkMode);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CARNalyzer',
      theme: _buildTheme(),
      darkTheme: _buildTheme(),
      themeAnimationDuration: const Duration(milliseconds: 250),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: _isLoadingPreferences
          ? TelaCarregamento(onContinuar: () {})
          : _initializationError != null
          ? Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.storage_rounded,
                        size: 48,
                        color: CoresAplicacao.red,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Não foi possível abrir o banco de dados local.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(_initializationError!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _carregarPreferencias,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : !_entrou
          ? TelaCarregamento(
              pronto: true,
              onContinuar: () => setState(() => _entrou = true),
            )
          : ShellPrincipal(
              abaInicial: 0,
              abrirMenuAoIniciar: true,
              isDarkMode: isDarkMode,
              onThemeChanged: _atualizarTema,
              persistencia: _persistencia,
              bancoDados: _bancoDados!,
              logsIniciais: _logsIniciais,
            ),
    );
  }
}

class ShellPrincipal extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;
  final PersistenciaLocal? persistencia;
  final BancoDadosLocal bancoDados;
  final List<EntradaLog> logsIniciais;
  final bool iniciarSimulacao;
  final int abaInicial;
  final bool abrirMenuAoIniciar;
  final VehicleNetworkProfile networkProfile;
  final Esp32BleClient? bleClient;

  const ShellPrincipal({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
    this.persistencia,
    required this.bancoDados,
    required this.logsIniciais,
    this.iniciarSimulacao = false,
    this.abaInicial = 1,
    this.abrirMenuAoIniciar = false,
    this.networkProfile = const Sear2NetworkProfile(),
    this.bleClient,
  });

  @override
  State<ShellPrincipal> createState() => _ShellPrincipalState();
}

class _ShellPrincipalState extends State<ShellPrincipal> {
  late int selected = widget.abaInicial;
  bool connected = false;
  bool _isConnecting = false;
  bool _disconnectRequested = false;
  bool _isFinalizingRecording = false;
  bool _isStartingRecording = false;
  bool isRecording = false;
  int recordingSeconds = 0;
  Timer? _recordingTimer;
  String brand = 'Fastback';
  String model = 'Impétus';
  String year = '2026';
  final List<EntradaLog> logs = [];
  late final Esp32BleClient _bleClient;
  late final DashboardController _dashboard;
  final LogAnalysisController _analysis = LogAnalysisController();
  final BleLineDecoder _lineDecoder = BleLineDecoder();
  final TelemetrySimulator _simulator = TelemetrySimulator();
  bool _simulationEnabled = false;
  bool _simulacaoPausada = false;
  bool _modoDirecao = false;
  EscolhaPainel _escolhaPainel = const EscolhaPainel.automatico();
  List<PainelMontado> _paineisMontados = const [];
  bool _fabDirecaoVisivel = true;
  bool _noFimDaPagina = false;
  bool _termosRecusados = false;
  Timer? _fabTimer;
  bool _menuVisivel = false;
  AppLifecycleListener? _aoVoltar;
  Timer? _verificacaoPeriodica;
  Completer<List<CodigoFalha>>? _leituraDtc;
  bool _modoDesenvolvedor = false;
  int _toquesVersao = 0;
  DateTime _ultimoToqueVersao = DateTime(0);
  final Stopwatch _recordingClock = Stopwatch();
  late final CanTelemetryDecoder _canDecoder;
  bool _deviceSimulation = false;
  Timer? _telemetryWatchdog;
  final Stopwatch _lastTelemetry = Stopwatch();
  final LiveFrameBuffer _liveFrames = LiveFrameBuffer();
  Timer? _canUiUpdate;
  Future<void> _frameSaveQueue = Future<void>.value();
  int? _activeLogId;
  EntradaLog? _activeLog;
  bool _frameSaveErrorShown = false;
  BleDevice? _connectedDevice;
  final Esp32UsbClient _usbClient = Esp32UsbClient();

  /// Conectado ao ESP32 pelo cabo USB, e não pelo Bluetooth.
  bool _viaUsb = false;

  String? get _nomeDispositivo =>
      _viaUsb ? _usbClient.nome : _connectedDevice?.name;
  Esp32Telemetry? _telemetry;
  LimitesAlerta _limites = const LimitesAlerta();
  StreamSubscription<Uint8List>? _telemetrySubscription;
  StreamSubscription<bool>? _connectionSubscription;

  @override
  void initState() {
    super.initState();
    _bleClient = widget.bleClient ?? Esp32BleClient();
    _dashboard = DashboardController(
      savedConfig: widget.persistencia?.carregarDashboard(),
      onSave: widget.persistencia?.salvarDashboard,
    );
    unawaited(_dashboard.initialize());
    _canDecoder = CanTelemetryDecoder(widget.networkProfile);
    logs.addAll(widget.logsIniciais);
    if (widget.iniciarSimulacao) _alternarSimulacao();
    if (selected == 1) _agendarSumicoFab();
    _menuVisivel = widget.abrirMenuAoIniciar && !widget.iniciarSimulacao;
    final persistence = widget.persistencia;
    if (persistence == null) return;

    _limites = persistence.carregarLimites();
    _modoDesenvolvedor = persistence.modoDesenvolvedor;
    _escolhaPainel = EscolhaPainel.ler(persistence.estiloPainel);
    _paineisMontados = _lerPaineisMontados(persistence.paineisMontados);
    final precisaAceite = persistence.termosAceitos != dataTermosUso;
    /*
    Quem já usava o app e acabou de atualizar vê as novidades desta versão
    na primeira abertura, depois do aceite dos termos se ele for pedido.
    */
    final versaoAnterior =
        persistence.versaoAberta ??
        (persistence.termosAceitos != null ? 'anterior' : null);
    final acabouDeAtualizar =
        versaoAnterior != null && versaoAnterior != chaveVersaoApp;
    unawaited(persistence.salvarVersaoAberta(chaveVersaoApp));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (precisaAceite) await _pedirAceiteTermos();
      if (acabouDeAtualizar && mounted && !_termosRecusados) {
        await mostrarNovidadesDaVersaoInstalada(context);
      }
    });
    AvisoVersao.pedidosNovidades.addListener(_abrirNovidades);
    Atualizador.instancia.addListener(_aoMudarAtualizacao);
    unawaited(_avisarVersaoNova(persistence));
    // Ao voltar para o app, confere de novo (no máximo a cada 30 minutos).
    _aoVoltar = AppLifecycleListener(
      onResume: () => unawaited(_avisarVersaoNova(persistence)),
    );
    // Com o app aberto em outra tela ou minimizado, confere a cada 30 minutos.
    _verificacaoPeriodica = Timer.periodic(
      const Duration(minutes: 30),
      (_) => unawaited(_avisarVersaoNova(persistence)),
    );
    final vehicle = persistence.carregarVeiculo();
    brand = vehicle.brand;
    model = vehicle.model;
    year = vehicle.year;
  }

  String _formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> conectar() async {
    if (_isConnecting) return;
    if (_simulationEnabled) {
      if (isRecording || _isStartingRecording) {
        _mostrarErroBluetooth(
          'Finalize a gravação simulada antes de conectar o ESP32.',
        );
        return;
      }
      _alternarSimulacao();
    }
    if (connected) {
      await _disconnectEsp32();
      return;
    }

    final device = await showDialog<BleDevice>(
      context: context,
      builder: (context) => _DialogoDispositivosBle(client: _bleClient),
    );
    if (device == null || !mounted) return;

    setState(() => _isConnecting = true);
    _diagnostico.bluetooth('Conectando em ${device.name ?? 'ESP32'}.');
    _iniciarContagemLinhas();
    try {
      await _bleClient.connect(device);
      _diagnostico.bluetooth('Conectado. Aguardando dados.');
      if (!mounted) {
        await _bleClient.disconnect();
        return;
      }
      setState(() {
        connected = true;
        _deviceSimulation = false;
        _connectedDevice = device;
        _telemetry = null;
        _lineDecoder.reset();
        _canDecoder.reset();
        _dashboard.clearReadings();
      });
      _telemetrySubscription = _bleClient
          .telemetryStream(device.deviceId)
          .listen(_receberTelemetria, onError: _onErroTelemetria);
      _connectionSubscription = _bleClient
          .connectionChanges(device.deviceId)
          .listen(_onEstadoConexao, onError: _onErroTelemetria);
      _telemetryWatchdog = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted &&
            _telemetry != null &&
            _lastTelemetry.elapsed.inSeconds >= 5) {
          _canDecoder.reset();
          setState(() => _telemetry = null);
        }
      });
    } catch (error, stackTrace) {
      debugPrint('Não foi possível conectar ao ESP32: $error\n$stackTrace');
      _diagnostico.bluetooth('Falha ao conectar: $error');
      _mostrarErroBluetooth(MensagensErro.bluetooth(error));
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  /*
  Conexão pelo cabo USB (OTG). Usa o mesmo caminho dos dados do Bluetooth:
  as linhas chegam pela serial e passam pelo mesmo decodificador.
  */
  Future<void> conectarUsb() async {
    if (_isConnecting) return;
    if (_simulationEnabled) {
      if (isRecording || _isStartingRecording) {
        _mostrarErroBluetooth(
          'Finalize a gravação simulada antes de conectar o ESP32.',
        );
        return;
      }
      _alternarSimulacao();
    }
    if (connected) {
      await _disconnectEsp32();
      return;
    }
    setState(() => _isConnecting = true);
    try {
      final dispositivos = await _usbClient.dispositivos();
      if (!mounted) return;
      _diagnostico.usb('${dispositivos.length} aparelho(s) USB encontrado(s).');
      if (dispositivos.isEmpty) {
        throw StateError(
          'Nenhum aparelho USB encontrado. Ligue o ESP32 no celular com um '
          'cabo ou adaptador OTG.',
        );
      }
      final escolhido = dispositivos.length == 1
          ? dispositivos.first
          : await showDialog<UsbDevice>(
              context: context,
              builder: (context) => SimpleDialog(
                title: const Text('Escolha o ESP32'),
                children: [
                  for (final d in dispositivos)
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, d),
                      child: Text(Esp32UsbClient.nomeDispositivo(d)),
                    ),
                ],
              ),
            );
      if (escolhido == null || !mounted) return;
      _iniciarContagemLinhas();
      final dados = await _usbClient.conectar(
        escolhido,
        aoDetectar: (velocidade) {
          if (mounted && velocidade < Esp32UsbClient.velocidades.first) {
            mostrarAviso(
              context,
              'ESP32 conectado a $velocidade bit/s. Com muito tráfego na rede '
              'CAN, alguns quadros podem se perder.',
            );
          }
        },
      );
      if (!mounted) {
        await _usbClient.desconectar();
        return;
      }
      setState(() {
        connected = true;
        _viaUsb = true;
        _deviceSimulation = false;
        _connectedDevice = null;
        _telemetry = null;
        _lineDecoder.reset();
        _canDecoder.reset();
        _dashboard.clearReadings();
      });
      _telemetrySubscription = dados.listen(
        _receberTelemetria,
        onError: _onErroTelemetria,
      );
      _connectionSubscription = _usbClient.conexao.listen(
        _onEstadoConexao,
        onError: _onErroTelemetria,
      );
      _telemetryWatchdog = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted &&
            _telemetry != null &&
            _lastTelemetry.elapsed.inSeconds >= 5) {
          _canDecoder.reset();
          setState(() => _telemetry = null);
        }
      });
    } catch (error, stackTrace) {
      debugPrint(
        'Não foi possível conectar ao ESP32 por USB: $error\n$stackTrace',
      );
      _diagnostico.usb('Falha ao conectar: $error');
      await _usbClient.desconectar();
      _mostrarErroBluetooth(
        error is StateError
            ? error.message
            : 'Não foi possível conectar ao ESP32 pelo cabo USB.',
      );
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _disconnectEsp32() async {
    setState(() => _isConnecting = true);
    _disconnectRequested = true;
    _registrarFimConexao(_viaUsb, 'Desconectado pelo app');
    try {
      if (_viaUsb) {
        await _usbClient.desconectar();
        _limparEstadoConexao();
        return;
      }
      await _bleClient.disconnect();
      _limparEstadoConexao();
    } catch (error, stackTrace) {
      debugPrint('Não foi possível desconectar do ESP32: $error\n$stackTrace');
      _mostrarErroBluetooth(MensagensErro.bluetooth(error));
    } finally {
      _disconnectRequested = false;
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _disconnectOnDispose() async {
    try {
      if (_viaUsb) {
        await _usbClient.desconectar();
        return;
      }
      await _bleClient.disconnect();
    } catch (error, stackTrace) {
      debugPrint('Erro ao encerrar BLE durante dispose: $error\n$stackTrace');
    }
  }

  void _limparEstadoConexao() {
    unawaited(_telemetrySubscription?.cancel());
    unawaited(_connectionSubscription?.cancel());
    _telemetrySubscription = null;
    _connectionSubscription = null;
    _connectedDevice = null;
    _telemetryWatchdog?.cancel();
    _canUiUpdate?.cancel();
    _canUiUpdate = null;
    _canDecoder.reset();
    _dashboard.clearReadings();
    _lineDecoder.reset();
    if (mounted) {
      setState(() {
        connected = false;
        _viaUsb = false;
        _deviceSimulation = false;
        _telemetry = null;
      });
    }
  }

  void _onEstadoConexao(bool isConnected) {
    if (!isConnected && mounted && connected && !_disconnectRequested) {
      final usb = _viaUsb;
      _registrarFimConexao(usb, 'Conexão perdida');
      unawaited(_disconnectOnDispose());
      _limparEstadoConexao();
      _mostrarErroBluetooth(
        usb
            ? 'O cabo USB do ESP32 foi desconectado.'
            : 'A conexão Bluetooth com o ESP32 foi encerrada.',
      );
    }
  }

  void _receberTelemetria(Uint8List chunk) {
    for (final line in _lineDecoder.add(chunk)) {
      // Pela serial também chegam mensagens de texto do firmware; só os JSON valem.
      if (!line.startsWith('{')) continue;
      _processarLinhaTelemetria(line);
    }
  }

  final _diagnostico = DiagnosticoConexao.instancia;
  int _linhasValidas = 0;
  int _linhasInvalidas = 0;
  DateTime? _inicioConexao;

  void _iniciarContagemLinhas() {
    _linhasValidas = 0;
    _linhasInvalidas = 0;
    _inicioConexao = DateTime.now();
  }

  /// Conta as linhas de uma conexão real com o ESP32 para o diagnóstico.
  void _contarLinha({required bool valida}) {
    if (!connected || _simulationEnabled) return;
    if (valida) {
      _linhasValidas++;
      if (_linhasValidas == 1) {
        final inicio = _inicioConexao;
        final espera = inicio == null
            ? ''
            : ' após ${DateTime.now().difference(inicio).inMilliseconds} ms';
        _diagnostico.registrar(
          _viaUsb ? 'USB' : 'BLE',
          'Primeira linha JSON válida$espera.',
        );
      }
    } else {
      _linhasInvalidas++;
      if (_linhasInvalidas <= 3) {
        _diagnostico.registrar(
          _viaUsb ? 'USB' : 'BLE',
          'Linha JSON inválida descartada.',
        );
      }
    }
  }

  void _registrarFimConexao(bool usb, String motivo) {
    final inicio = _inicioConexao;
    final duracao = inicio == null
        ? ''
        : ', ${DateTime.now().difference(inicio).inSeconds} s conectado';
    _diagnostico.registrar(
      usb ? 'USB' : 'BLE',
      '$motivo: $_linhasValidas linhas JSON válidas, '
      '$_linhasInvalidas inválidas$duracao.',
    );
  }

  void _alternarSimulacao() {
    if (isRecording || _isStartingRecording || connected || _isConnecting) {
      return;
    }
    setState(() {
      _simulationEnabled = !_simulationEnabled;
      _simulacaoPausada = false;
      _deviceSimulation = false;
      _telemetry = null;
      _lineDecoder.reset();
      _canDecoder.reset();
      _dashboard.clearReadings();
    });
    if (_simulationEnabled) {
      _simulator.start(_receberTelemetria);
    } else {
      _simulator.stop();
    }
  }

  void _processarLinhaTelemetria(String line) {
    try {
      final decoded = jsonDecode(line);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('O pacote não é um objeto JSON.');
      }
      _contarLinha(valida: true);
      if (decoded['type'] == 'can_frame') {
        _processarFrameCan(decoded, line);
        return;
      }
      if (decoded['type'] == 'dtc') {
        _receberDtcs(decoded);
        return;
      }
      final telemetry = Esp32Telemetry.fromJson(decoded);
      _dashboard.ingestTelemetry(
        telemetry,
        simulation: _simulationEnabled || decoded['source'] == 'simulation',
      );
      if (isRecording && !_isFinalizingRecording) {
        _liveFrames.add(
          LiveFrame(
            receivedAt: DateTime.now().toUtc(),
            label: 'TELEMETRIA',
            payload: line,
            details: decoded['source'] == 'simulation'
                ? 'SIMULAÇÃO • JSON'
                : 'ESP32 • JSON',
          ),
        );
      }
      _lastTelemetry
        ..reset()
        ..start();
      if (mounted) {
        setState(() {
          _telemetry = telemetry;
          _deviceSimulation = decoded['source'] == 'simulation';
        });
      }
      final activeLog = _activeLog;
      if (_deviceSimulation &&
          isRecording &&
          !_isFinalizingRecording &&
          activeLog != null &&
          activeLog.sourceDevice != 'simulation') {
        final simulatedLog = activeLog.copyWith(
          sourceDevice: 'simulation',
          summary: 'SIMULAÇÃO • Gravação de dados fictícios em andamento',
        );
        _activeLog = simulatedLog;
        _frameSaveQueue = _frameSaveQueue.then((_) async {
          try {
            await widget.bancoDados.atualizarLog(simulatedLog);
          } on Exception catch (error, stackTrace) {
            _mostrarErroPersistencia(
              'identificar a sessão simulada',
              error,
              stackTrace,
            );
          }
        });
      }
      _salvarFrameDeTelemetria(telemetry, line);
    } on FormatException catch (error, stackTrace) {
      _contarLinha(valida: false);
      debugPrint('Pacote BLE de telemetria inválido: $error\n$stackTrace');
    }
  }

  void _processarFrameCan(Map<String, dynamic> json, String payload) {
    final logId = _activeLogId;
    final frame = FrameCan.fromJson(
      logId: logId ?? 0,
      capturedAt: DateTime.now().toUtc(),
      json: json,
      rawPayload: payload,
    );
    _dashboard.ingestFrame(
      frame,
      simulation:
          _simulationEnabled ||
          _deviceSimulation ||
          json['source'] == 'simulation',
    );
    final telemetry = _canDecoder.add(frame);
    if (telemetry != null &&
        mounted &&
        !_simulationEnabled &&
        !_deviceSimulation) {
      _dashboard.ingestTelemetry(telemetry, simulation: false);
      _lastTelemetry
        ..reset()
        ..start();
      _canUiUpdate ??= Timer(const Duration(milliseconds: 100), () {
        _canUiUpdate = null;
        if (mounted) {
          setState(
            () => _telemetry = _canDecoder.snapshot(DateTime.now().toUtc()),
          );
        }
      });
      if (telemetry.isComplete) _salvarFrameDeTelemetria(telemetry, payload);
    }
    if (!isRecording || _isFinalizingRecording || logId == null) return;
    _liveFrames.add(
      LiveFrame.can(
        frame,
        simulation:
            _simulationEnabled ||
            _deviceSimulation ||
            json['source'] == 'simulation',
        speed: telemetry?.hasSignal('speedKmh') == true
            ? telemetry!.speedKmh
            : null,
      ),
    );
    _frameSaveQueue = _frameSaveQueue.then((_) async {
      try {
        await widget.bancoDados.salvarFrameCan(frame);
      } on Exception catch (error, stackTrace) {
        debugPrint('Não foi possível salvar um frame CAN: $error\n$stackTrace');
        if (!_frameSaveErrorShown && mounted) {
          _frameSaveErrorShown = true;
          _mostrarErroBluetooth(
            'Um frame CAN não pôde ser salvo. ${MensagensErro.geral(error)}',
          );
        }
      }
    });
  }

  void _salvarFrameDeTelemetria(Esp32Telemetry telemetry, String payload) {
    if (!telemetry.isComplete) return;
    final logId = _activeLogId;
    if (!isRecording || _isFinalizingRecording || logId == null) return;

    final frame = FrameTelemetria(
      logId: logId,
      capturedAt: DateTime.now().toUtc(),
      speedKmh: telemetry.speedKmh,
      rpm: telemetry.rpm,
      odometerKm: telemetry.odometerKm,
      coolantTempC: telemetry.coolantTempC,
      batteryVoltage: telemetry.batteryVoltage,
      rawPayload: payload,
    );

    _frameSaveQueue = _frameSaveQueue.then((_) async {
      try {
        await widget.bancoDados.salvarFrame(frame);
      } on Exception catch (error, stackTrace) {
        debugPrint('Não foi possível salvar um frame BLE: $error\n$stackTrace');
        if (!_frameSaveErrorShown && mounted) {
          _frameSaveErrorShown = true;
          _mostrarErroBluetooth(
            'Um frame recebido não pôde ser salvo no log. '
            '${MensagensErro.geral(error)}',
          );
        }
      }
    });
  }

  void _onErroTelemetria(Object error, StackTrace stackTrace) {
    debugPrint('Erro no fluxo BLE do ESP32: $error\n$stackTrace');
    _diagnostico.registrar(_viaUsb ? 'USB' : 'BLE', 'Erro nos dados: $error');
    _mostrarErroBluetooth(MensagensErro.bluetooth(error));
  }

  void _mostrarErroBluetooth(String message) {
    if (!mounted) return;
    mostrarAviso(context, message, tipo: TipoAviso.erro);
  }

  void atualizarVeiculo(String nextBrand, String nextModel, String nextYear) {
    setState(() {
      brand = nextBrand;
      model = nextModel;
      year = nextYear;
    });
    final persistence = widget.persistencia;
    if (persistence != null) {
      unawaited(
        persistence.salvarVeiculo(
          VeiculoPersistido(brand: nextBrand, model: nextModel, year: nextYear),
        ),
      );
    }
  }

  /// Resposta do ESP32 a um pedido de leitura de DTCs. Aceita a lista de
  /// códigos pronta (`codes`) ou os bytes do modo 03 em hexadecimal (`data`).
  void _receberDtcs(Map<String, dynamic> json) {
    final pendente = _leituraDtc;
    if (pendente == null || pendente.isCompleted) return;
    final codes = json['codes'];
    final data = json['data'];
    if (codes is List) {
      pendente.complete([
        for (final c in codes) CodigoFalha('$c'.toUpperCase()),
      ]);
    } else if (data is String) {
      pendente.complete(
        CodigoFalha.decodificarModo03([
          for (var i = 0; i + 1 < data.length; i += 2)
            int.parse(data.substring(i, i + 2), radix: 16),
        ]),
      );
    } else {
      pendente.completeError(
        const FormatException('Resposta de diagnóstico inválida.'),
      );
    }
  }

  Future<List<CodigoFalha>> lerDtcs() async {
    if (_simulationEnabled) {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      return const [
        CodigoFalha('P0301'),
        CodigoFalha('P0420'),
        CodigoFalha('P0128'),
      ];
    }
    if (!connected) {
      throw StateError(
        'Conecte o ESP32 ou ative a simulação para ler os códigos de falha.',
      );
    }
    final pendente = Completer<List<CodigoFalha>>();
    _leituraDtc = pendente;
    final pedido = jsonEncode({'cmd': 'read_dtc'});
    if (_viaUsb) {
      await _usbClient.enviarComando(pedido);
    } else {
      await _bleClient.sendCommand(pedido);
    }
    try {
      return await pendente.future.timeout(const Duration(seconds: 6));
    } on TimeoutException {
      throw StateError(
        'O ESP32 não respondeu ao pedido de diagnóstico. O firmware atual '
        'funciona só em modo de escuta e ainda não envia o pedido de DTCs ao '
        'veículo.',
      );
    } finally {
      _leituraDtc = null;
    }
  }

  void _pausarSimulacao() {
    if (!_simulationEnabled) return;
    setState(() => _simulacaoPausada = !_simulacaoPausada);
    if (_simulacaoPausada) {
      _simulator.pause();
    } else {
      _simulator.start(_receberTelemetria);
    }
  }

  /// Easter egg: 5 toques seguidos na versão liberam a simulação.
  void _tocarVersao() {
    final agora = DateTime.now();
    if (agora.difference(_ultimoToqueVersao) > const Duration(seconds: 2)) {
      _toquesVersao = 0;
    }
    _ultimoToqueVersao = agora;
    _toquesVersao++;
    final faltam = 5 - _toquesVersao;
    if (faltam > 0) {
      if (_toquesVersao >= 2) {
        mostrarAviso(
          context,
          _modoDesenvolvedor
              ? 'Faltam $faltam toques para desativar o modo Entusiasta Automotivo.'
              : 'Faltam $faltam toques para ativar o modo Entusiasta Automotivo.',
        );
      }
      return;
    }
    _toquesVersao = 0;
    final ativo = !_modoDesenvolvedor;
    if (!ativo && _simulationEnabled && !isRecording) _alternarSimulacao();
    setState(() => _modoDesenvolvedor = ativo);
    unawaited(
      widget.persistencia?.salvarModoDesenvolvedor(ativo) ??
          Future<void>.value(),
    );
    mostrarAviso(
      context,
      ativo
          ? 'Modo Entusiasta Automotivo ativado: a simulação está disponível no topo.'
          : 'Modo Entusiasta Automotivo desativado.',
      tipo: TipoAviso.sucesso,
    );
  }

  static List<PainelMontado> _lerPaineisMontados(String? json) {
    if (json == null) return const [];
    try {
      final lista = jsonDecode(json);
      if (lista is! List) return const [];
      return [
        for (final item in lista.take(3))
          if (PainelMontado.fromJson(item) case final painel?) painel,
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<void> _pedirAceiteTermos() async {
    if (!mounted) return;
    final resposta = await mostrarAceiteTermos(context);
    if (!mounted) return;
    if (resposta == RespostaTermos.recusou) {
      /*
      Sem o aceite o app fica bloqueado. No navegador o app não consegue se
      fechar, então a tela de bloqueio é que impede o uso.
      */
      setState(() => _termosRecusados = true);
      if (!kIsWeb) unawaited(SystemNavigator.pop());
      return;
    }
    unawaited(
      widget.persistencia?.salvarTermosAceitos(dataTermosUso) ??
          Future<void>.value(),
    );
    if (resposta == RespostaTermos.naoLeu) {
      mostrarAviso(
        context,
        'Tudo bem, quase ninguém lê. Só não esquece da regra principal: nada de celular na mão dirigindo.',
      );
    }
  }

  /// Fora do modo Entusiasta, estilo ou painel próprio vira Automático.
  EscolhaPainel get _escolhaEfetiva =>
      _modoDesenvolvedor ||
          _escolhaPainel.automatico ||
          (_escolhaPainel.estilo == null && _escolhaPainel.montado == null)
      ? _escolhaPainel
      : const EscolhaPainel.automatico();

  void _abrirMenu() {
    setState(() => _menuVisivel = true);
  }

  Offset? _inicioArrasto, _fimArrasto;

  void _deslizarAba(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final vertical = details.velocity.pixelsPerSecond.dy.abs();
    final inicio = _inicioArrasto, fim = _fimArrasto;
    _inicioArrasto = _fimArrasto = null;
    /*
    Só troca de aba num arrasto bem deitado. Rolagem meio torta para cima
    ou para baixo não muda a aba.
    */
    if (velocity.abs() < 450 || velocity.abs() < vertical * 2) return;
    if (inicio != null && fim != null) {
      final andou = fim - inicio;
      if (andou.dy.abs() * 1.5 > andou.dx.abs()) return;
    }
    final next = (selected + (velocity < 0 ? 1 : -1)).clamp(0, 3);
    if (next == selected) return;
    setState(() {
      selected = next;
      _fabDirecaoVisivel = true;
      _noFimDaPagina = false;
      _agendarSumicoFab();
    });
  }

  void _entrarModoDirecao() {
    setState(() => _modoDirecao = true);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _sairModoDirecao() {
    setState(() => _modoDirecao = false);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  /*
  Botão flutuante do Modo Painel: some perto do fim da página e depois de
  alguns segundos parado; volta ao tocar a tela ou rolar, menos no fim.
  */
  bool _aoRolar(ScrollNotification n) {
    if (selected != 1 || n.depth != 0) return false;
    if (axisDirectionToAxis(n.metrics.axisDirection) != Axis.vertical) {
      return false;
    }
    final m = n.metrics;
    _noFimDaPagina =
        m.maxScrollExtent > 0 && m.maxScrollExtent - m.pixels <= 90;
    if (_noFimDaPagina) {
      _fabTimer?.cancel();
      if (_fabDirecaoVisivel) setState(() => _fabDirecaoVisivel = false);
    } else {
      _mostrarFabPorUmTempo();
    }
    return false;
  }

  void _mostrarFabPorUmTempo() {
    if (selected != 1 || _noFimDaPagina) return;
    if (!_fabDirecaoVisivel) setState(() => _fabDirecaoVisivel = true);
    _agendarSumicoFab();
  }

  void _agendarSumicoFab() {
    _fabTimer?.cancel();
    _fabTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _fabDirecaoVisivel) {
        setState(() => _fabDirecaoVisivel = false);
      }
    });
  }

  Widget? _botaoModoPainel({bool comBarraDeAbas = true}) {
    if (selected != 1) return null;
    final visivel = _fabDirecaoVisivel;
    /*
    O botão desce e some atrás da barra das abas: o recorte vai até a borda
    de cima da barra, então ele não passa por cima dela.
    */
    return IgnorePointer(
      ignoring: !visivel,
      child: ClipRect(
        clipper: _AteABarraDeAbas(
          comBarraDeAbas ? kFloatingActionButtonMargin : 200,
        ),
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 380),
          curve: visivel ? Curves.easeOutCubic : Curves.easeInCubic,
          offset: visivel ? Offset.zero : const Offset(0, 1.5),
          child: Transform.scale(
            scale: 0.85,
            alignment: Alignment.bottomRight,
            child: FloatingActionButton.extended(
              onPressed: _entrarModoDirecao,
              backgroundColor: CoresAplicacao.surface,
              foregroundColor: CoresAplicacao.text,
              icon: const Icon(Icons.directions_car_filled_outlined),
              label: const Text('Modo Painel'),
            ),
          ),
        ),
      ),
    );
  }

  /*
  O botão do Modo Painel fica dentro do corpo da tela, e não no lugar do
  botão flutuante do Scaffold. Assim os avisos aparecem embaixo de tudo, e
  o botão some atrás da barra das abas.
  */
  Widget _comBotaoModoPainel(Widget corpo, {bool comBarraDeAbas = true}) {
    final botao = _botaoModoPainel(comBarraDeAbas: comBarraDeAbas);
    if (botao == null) return corpo;
    return Stack(
      children: [
        Positioned.fill(child: corpo),
        Positioned(
          right: kFloatingActionButtonMargin,
          bottom: kFloatingActionButtonMargin,
          child: botao,
        ),
      ],
    );
  }

  void atualizarLimites(LimitesAlerta limites) {
    setState(() => _limites = limites);
    final persistence = widget.persistencia;
    if (persistence != null) unawaited(persistence.salvarLimites(limites));
  }

  Future<void> adicionarLog(EntradaLog log) async {
    try {
      final savedLog = await widget.bancoDados.criarLog(log);
      if (!mounted) return;
      setState(() => logs.insert(0, savedLog));
    } on Exception catch (error, stackTrace) {
      _mostrarErroPersistencia('salvar o log', error, stackTrace);
    }
  }

  Future<void> atualizarLog(EntradaLog log) async {
    try {
      await widget.bancoDados.atualizarLog(log);
      if (!mounted) return;
      setState(() {
        final index = logs.indexWhere((existing) => existing.id == log.id);
        if (index >= 0) logs[index] = log;
      });
    } on Exception catch (error, stackTrace) {
      _mostrarErroPersistencia('atualizar o log', error, stackTrace);
    }
  }

  Future<bool> excluirLog(EntradaLog log) async {
    final id = log.id;
    if (id == null) return false;
    try {
      await widget.bancoDados.excluirLog(id);
      if (!mounted) return true;
      setState(() => logs.removeWhere((entry) => entry.id == id));
      return true;
    } on Exception catch (error, stackTrace) {
      _mostrarErroPersistencia('excluir o log', error, stackTrace);
      return false;
    }
  }

  void _mostrarErroPersistencia(
    String acao,
    Object error,
    StackTrace stackTrace,
  ) {
    debugPrint('Não foi possível $acao: $error\n$stackTrace');
    if (!mounted) return;
    mostrarAviso(
      context,
      'Não foi possível $acao. ${MensagensErro.geral(error)}',
      tipo: TipoAviso.erro,
    );
  }

  void alternarGravacao() => unawaited(_alternarGravacao());

  Future<void> _alternarGravacao() async {
    if (_isStartingRecording) return;
    if (isRecording) {
      if (_isFinalizingRecording) return;
      final activeLog = _activeLog;
      final activeLogId = _activeLogId;
      if (activeLog == null || activeLogId == null) {
        _mostrarErroBluetooth('Não foi possível identificar a gravação ativa.');
        return;
      }
      _isFinalizingRecording = true;
      try {
        await _frameSaveQueue;
        final durationSeconds = _recordingClock.elapsed.inSeconds;
        final summary = activeLog.sourceDevice == 'simulation'
            ? 'SIMULAÇÃO • Dados fictícios do veículo'
            : connected
            ? 'Sessão gravada com telemetria BLE ativa'
            : 'Sessão gravada sem conexão BLE';
        await widget.bancoDados.finalizarLog(
          id: activeLogId,
          durationSeconds: durationSeconds,
          summary: summary,
        );
        final completedLog = activeLog.copyWith(
          durationSeconds: durationSeconds,
          summary: summary,
          status: EntradaLog.completedStatus,
        );
        _recordingClock.stop();
        _recordingTimer?.cancel();
        _recordingTimer = null;
        _activeLogId = null;
        _activeLog = null;
        _frameSaveErrorShown = false;
        if (mounted) {
          setState(() {
            isRecording = false;
            logs.insert(0, completedLog);
          });
        }
      } on Exception catch (error, stackTrace) {
        _mostrarErroPersistencia('finalizar a gravação', error, stackTrace);
      } finally {
        _isFinalizingRecording = false;
      }
      return;
    }

    if (!_simulationEnabled && !connected) {
      _mostrarErroBluetooth(
        'Conecte o ESP32 para iniciar uma gravação no modo normal.',
      );
      return;
    }
    final startedAt = DateTime.now();
    final log = EntradaLog(
      vehicle: '$brand $model $year',
      durationSeconds: 0,
      timestamp: startedAt
          .toLocal()
          .toString()
          .substring(0, 16)
          .replaceFirst('T', ' '),
      summary: _simulationEnabled || _deviceSimulation
          ? 'SIMULAÇÃO • Gravação de dados fictícios em andamento'
          : 'Gravação em andamento',
      status: EntradaLog.recordingStatus,
      sourceDevice: _simulationEnabled || _deviceSimulation
          ? 'simulation'
          : _nomeDispositivo ?? _connectedDevice?.deviceId,
    );
    try {
      _isStartingRecording = true;
      final savedLog = await widget.bancoDados.iniciarLog(log);
      if (!mounted) return;
      if (!_simulationEnabled && !connected) {
        final interrupted = savedLog.copyWith(
          status: EntradaLog.interruptedStatus,
          summary: 'Conexão com o ESP32 perdida ao iniciar a gravação',
        );
        await widget.bancoDados.atualizarLog(interrupted);
        if (mounted) {
          setState(() => logs.insert(0, interrupted));
          _mostrarErroBluetooth('Conecte novamente o ESP32 para gravar.');
        }
        return;
      }
      _activeLog = savedLog;
      _activeLogId = savedLog.id;
      _frameSaveQueue = Future<void>.value();
      _frameSaveErrorShown = false;
      _liveFrames.clear();
      setState(() {
        isRecording = true;
        recordingSeconds = 0;
      });

      _recordingClock
        ..reset()
        ..start();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) {
          _recordingClock.stop();
          _recordingTimer?.cancel();
          _recordingTimer = null;
          return;
        }

        setState(() {
          recordingSeconds = _recordingClock.elapsed.inSeconds;
        });
      });
    } on Exception catch (error, stackTrace) {
      _mostrarErroPersistencia('iniciar a gravação', error, stackTrace);
    } finally {
      _isStartingRecording = false;
    }
  }

  Future<void> _avisarVersaoNova(PersistenciaLocal persistencia) async {
    await AvisoVersao.iniciar();
    unawaited(VerificacaoFundo.agendar());
    await persistencia.recarregar();
    await AvisoVersao.verificar(
      jaAvisada: persistencia.versaoAvisada,
      salvarAvisada: persistencia.salvarVersaoAvisada,
    );
  }

  /// Toque na notificação de versão nova: vai para Sobre e mostra as novidades.
  EtapaAtualizacao _etapaAnterior = EtapaAtualizacao.nenhuma;

  /*
  Quando o download da atualização termina sem o instalador abrir sozinho,
  avisa em qualquer tela, para a pessoa não precisar procurar no Sobre.
  */
  void _aoMudarAtualizacao() {
    final atualizador = Atualizador.instancia;
    final anterior = _etapaAnterior;
    _etapaAnterior = atualizador.etapa;
    if (!mounted ||
        anterior != EtapaAtualizacao.baixando ||
        atualizador.etapa != EtapaAtualizacao.pronta ||
        atualizador.instalaAoTerminar) {
      return;
    }
    final versao = atualizador.disponivel?.rotulo ?? '';
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Atualização $versao baixada.'),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: 'INSTALAR',
            onPressed: () => unawaited(atualizador.instalar()),
          ),
        ),
      );
  }

  void _abrirNovidades() {
    if (!mounted) return;
    setState(() {
      selected = 3;
      _menuVisivel = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(mostrarNovidades(context));
    });
  }

  @override
  void dispose() {
    _aoVoltar?.dispose();
    _verificacaoPeriodica?.cancel();
    AvisoVersao.pedidosNovidades.removeListener(_abrirNovidades);
    Atualizador.instancia.removeListener(_aoMudarAtualizacao);
    _simulator.stop();
    _dashboard.dispose();
    _analysis.dispose();
    _canUiUpdate?.cancel();
    _liveFrames.dispose();
    _telemetryWatchdog?.cancel();
    _recordingTimer?.cancel();
    _fabTimer?.cancel();
    unawaited(_telemetrySubscription?.cancel());
    unawaited(_connectionSubscription?.cancel());
    unawaited(_disconnectOnDispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      PaginaVeiculo(
        connected: connected,
        brand: brand,
        model: model,
        year: year,
        isDarkMode: widget.isDarkMode,
        isRecording: isRecording,
        onThemeChanged: widget.onThemeChanged,
        onConnect: () => unawaited(conectar()),
        onConnectUsb: Esp32UsbClient.suportado
            ? () => unawaited(conectarUsb())
            : null,
        viaUsb: _viaUsb,
        isConnecting: _isConnecting,
        deviceName: _nomeDispositivo,
        onVehicleChanged: atualizarVeiculo,
        limites: _limites,
        onLimitesChanged: atualizarLimites,
        onLerDtcs: lerDtcs,
        onToggleRecording: alternarGravacao,
      ),
      PaginaTelemetria(
        connected: connected,
        brand: brand,
        model: model,
        year: year,
        isDarkMode: widget.isDarkMode,
        isRecording: isRecording,
        recordingSeconds: recordingSeconds,
        telemetry: _telemetry,
        dashboard: _dashboard,
        analysis: _analysis,
        temaSimples: painelNoModoSimplesLigado
            ? temaDaEscolha(_escolhaEfetiva, brand, _paineisMontados)
            : null,
        onOpenLogs: () => setState(() => selected = 2),
        onLogRecorded: (log) => unawaited(adicionarLog(log)),
        onRecordingStateChanged: (recording, seconds) {
          setState(() {
            isRecording = recording;
            recordingSeconds = seconds;
          });
        },
        onToggleRecording: alternarGravacao,
      ),
      PaginaLogs(
        analysis: _analysis,
        onAnalyzeFile: () {
          _dashboard.setMode(DashboardMode.expert);
          _dashboard.setExpertGraph(true);
          setState(() => selected = 1);
        },
        logs: logs,
        onLoadFrames: widget.bancoDados.listarFrames,
        onLoadCanFrames: widget.bancoDados.listarFramesCan,
        onUpdateLog: atualizarLog,
        onDeleteLog: excluirLog,
        onExportDatabase: () async {
          final bytes = await widget.bancoDados.exportarBanco();
          return salvarArquivo(
            bytes,
            'carnalyzer.db',
            'application/vnd.sqlite3',
          );
        },
        mostrarAnuncio:
            selected == 2 &&
            bannerPermitido(aba: selected, gravando: isRecording),
      ),
      PaginaSobre(
        onVersao: _tocarVersao,
        mostrarAnuncio:
            selected == 3 &&
            bannerPermitido(aba: selected, gravando: isRecording),
      ),
    ];

    final palette = PaletaApp.of(context);
    final statusText = _simulacaoPausada
        ? 'SIMULAÇÃO • Pausada'
        : _simulationEnabled || _deviceSimulation
        ? 'SIMULAÇÃO • Dados fictícios'
        : connected
        ? _telemetry == null || _telemetry!.availableSignals.isEmpty
              ? 'ESP32 • Aguardando telemetria válida'
              : 'ESP32 • Conexão real'
        : 'ESP32 • Desconectado';
    final statusColor = _simulationEnabled || _deviceSimulation
        ? CoresAplicacao.brandOrange
        : connected
        ? (_telemetry == null || _telemetry!.availableSignals.isEmpty
              ? CoresAplicacao.yellow
              : CoresAplicacao.green)
        : CoresAplicacao.red;
    final alertas = _limites.avaliar(_telemetry);
    final canToggleSimulation =
        !(isRecording || _isStartingRecording || connected || _isConnecting);

    final content = Column(
      children: [
        _FaixaStatus(
          onMenu: _abrirMenu,
          simulationPaused: _simulationEnabled ? _simulacaoPausada : null,
          onPauseSimulation: _pausarSimulacao,
          icon: _simulationEnabled
              ? Icons.science_outlined
              : connected
              ? Icons.bluetooth_connected
              : Icons.bluetooth_disabled,
          text: statusText,
          color: statusColor,
          deviceName: connected ? _nomeDispositivo : null,
          simulationEnabled: _simulationEnabled,
          showSimulation: _modoDesenvolvedor || _simulationEnabled,
          onSimulationChanged: canToggleSimulation
              ? (_) => _alternarSimulacao()
              : null,
          simulationHint: canToggleSimulation
              ? null
              : isRecording
              ? 'Finalize a gravação para trocar a fonte'
              : 'Desconecte o ESP32 para simular',
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          child: alertas.isEmpty
              ? const SizedBox(width: double.infinity)
              : _FaixaAlertas(alertas: alertas),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          child: isRecording
              ? _FaixaGravacao(
                  duration: _formatDuration(recordingSeconds),
                  lit: recordingSeconds.isEven,
                  isDarkMode: widget.isDarkMode,
                  onStop: alternarGravacao,
                  onOpenFrames: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      child: SizedBox(
                        height:
                            (MediaQuery.sizeOf(context).height -
                                MediaQuery.viewInsetsOf(context).bottom) *
                            0.8,
                        child: LiveFramesPanel(buffer: _liveFrames),
                      ),
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        Expanded(
          child: AnimatedBuilder(
            animation: _dashboard,
            builder: (context, child) => SelectionArea(
              /*
              Toques que começam no gráfico ficam com o gráfico; no resto da
              tela o arrasto lateral troca de aba. O detector fica dentro da
              SelectionArea para o arrasto de seleção do toque não ganhar a
              disputa pelo gesto, e usa a mesma sensibilidade do sistema que a
              rolagem da página.
              */
              child: RawGestureDetector(
                gestures: {
                  _ArrastoEntreAbas:
                      GestureRecognizerFactoryWithHandlers<_ArrastoEntreAbas>(
                        _ArrastoEntreAbas.new,
                        (r) => r
                          ..onDown = ((d) => _inicioArrasto = d.globalPosition)
                          ..onUpdate = ((d) => _fimArrasto = d.globalPosition)
                          ..onEnd = _deslizarAba
                          ..gestureSettings = MediaQuery.gestureSettingsOf(
                            context,
                          ),
                      ),
                },
                child: child,
              ),
            ),
            child: IndexedStack(index: selected, children: pages),
          ),
        ),
      ],
    );

    const destinations = [
      (Icons.tune_outlined, Icons.tune, 'Veículo'),
      (Icons.monitor_heart_outlined, Icons.monitor_heart, 'Telemetria'),
      (Icons.list_alt_outlined, Icons.list_alt, 'Logs'),
      (Icons.info_outline, Icons.info, 'Sobre'),
    ];

    if (_termosRecusados) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.gavel_outlined, size: 48),
                  const SizedBox(height: 12),
                  const Text(
                    'Sem aceitar os termos de uso não dá para usar o CARNalyzer.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      setState(() => _termosRecusados = false);
                      unawaited(_pedirAceiteTermos());
                    },
                    icon: const Icon(Icons.description_outlined),
                    label: const Text('Rever os termos'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (_modoDirecao) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _sairModoDirecao();
        },
        child: ModoDirecao(
          telemetry: _telemetry,
          statusText: statusText,
          statusColor: statusColor,
          onSair: _sairModoDirecao,
          /*
          Fora do modo Entusiasta, estilo ou painel próprio escolhido vira
          Automático. A escolha salva fica guardada e volta quando o modo é
          ativado de novo.
          */
          escolha: _escolhaEfetiva,
          modoEntusiasta: _modoDesenvolvedor,
          paineisMontados: _paineisMontados,
          onPaineisMontadosChanged: (lista) {
            setState(() => _paineisMontados = lista);
            unawaited(
              widget.persistencia?.salvarPaineisMontados(
                    jsonEncode([for (final painel in lista) painel.toJson()]),
                  ) ??
                  Future<void>.value(),
            );
          },
          marca: brand,
          versao: model,
          ano: year,
          onEscolhaChanged: (escolha) {
            setState(() => _escolhaPainel = escolha);
            unawaited(
              widget.persistencia?.salvarEstiloPainel(escolha.nomeSalvo) ??
                  Future<void>.value(),
            );
          },
        ),
      );
    }
    if (_menuVisivel) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _menuVisivel = false);
        },
        child: MenuPrincipal(
          onVersao: _tocarVersao,
          onAbrir: (aba) => setState(() {
            _menuVisivel = false;
            selected = aba;
            _fabDirecaoVisivel = true;
            _noFimDaPagina = false;
            _agendarSumicoFab();
          }),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        if (wide) {
          return Scaffold(
            body: _comBotaoModoPainel(
              SafeArea(
                child: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: selected,
                      onDestinationSelected: (index) => setState(() {
                        selected = index;
                        _fabDirecaoVisivel = true;
                        _noFimDaPagina = false;
                        _agendarSumicoFab();
                      }),
                      labelType: NavigationRailLabelType.all,
                      leading: Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 16),
                        child: Tooltip(
                          message: 'Menu inicial',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _abrirMenu,
                            child: LogoCarnalyzer(size: 40, palette: palette),
                          ),
                        ),
                      ),
                      destinations: [
                        for (final d in destinations)
                          NavigationRailDestination(
                            icon: Icon(d.$1),
                            selectedIcon: Icon(d.$2),
                            label: Text(d.$3),
                          ),
                      ],
                    ),
                    VerticalDivider(width: 1, color: palette.borda),
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            child: Listener(
                              onPointerDown: (_) => _mostrarFabPorUmTempo(),
                              child: NotificationListener<ScrollNotification>(
                                onNotification: _aoRolar,
                                child: content,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              comBarraDeAbas: false,
            ),
          );
        }
        return Scaffold(
          body: _comBotaoModoPainel(
            SafeArea(
              child: Listener(
                onPointerDown: (_) => _mostrarFabPorUmTempo(),
                child: NotificationListener<ScrollNotification>(
                  onNotification: _aoRolar,
                  child: content,
                ),
              ),
            ),
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NavigationBar(
                selectedIndex: selected,
                onDestinationSelected: (index) => setState(() {
                  selected = index;
                  _fabDirecaoVisivel = true;
                  _noFimDaPagina = false;
                  _agendarSumicoFab();
                }),
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [
                  for (final d in destinations)
                    NavigationDestination(
                      icon: Icon(d.$1),
                      selectedIcon: Icon(d.$2),
                      label: d.$3,
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FaixaStatus extends StatelessWidget {
  final VoidCallback onMenu;
  final bool? simulationPaused;
  final VoidCallback onPauseSimulation;
  final IconData icon;
  final String text;
  final Color color;
  final String? deviceName;
  final bool simulationEnabled;
  final bool showSimulation;
  final ValueChanged<bool>? onSimulationChanged;
  final String? simulationHint;

  const _FaixaStatus({
    required this.onMenu,
    required this.simulationPaused,
    required this.onPauseSimulation,
    required this.icon,
    required this.text,
    required this.color,
    required this.deviceName,
    required this.simulationEnabled,
    required this.showSimulation,
    required this.onSimulationChanged,
    required this.simulationHint,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 6, 4),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Menu inicial',
              visualDensity: VisualDensity.compact,
              onPressed: onMenu,
              icon: Icon(Icons.apps, size: 20, color: palette.textoSuave),
            ),
            PontoStatus(color: color, glow: color == CoresAplicacao.green),
            const SizedBox(width: 8),
            Icon(icon, size: 16, color: palette.textoSuave),
            const SizedBox(width: 6),
            Expanded(
              child: TextoRolante(
                text,
                estilo: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.texto,
                ),
              ),
            ),
            if (simulationPaused != null)
              IconButton(
                tooltip: simulationPaused!
                    ? 'Continuar simulação'
                    : 'Pausar simulação',
                visualDensity: VisualDensity.compact,
                onPressed: onPauseSimulation,
                icon: Icon(
                  simulationPaused! ? Icons.play_arrow : Icons.pause,
                  size: 20,
                ),
              ),
            if (showSimulation)
              Tooltip(
                message: simulationHint ?? 'Alternar telemetria simulada',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Simular',
                      style: TextStyle(fontSize: 12, color: palette.textoSuave),
                    ),
                    Semantics(
                      label: 'Simular dados do veículo',
                      child: Transform.scale(
                        scale: .8,
                        child: Switch.adaptive(
                          value: simulationEnabled,
                          onChanged: onSimulationChanged,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FaixaAlertas extends StatelessWidget {
  final List<AlertaTelemetria> alertas;

  const _FaixaAlertas({required this.alertas});

  @override
  Widget build(BuildContext context) {
    final critico = alertas.any((a) => a.nivel == NivelAlerta.critico);
    final color = critico ? CoresAplicacao.red : CoresAplicacao.yellow;
    final palette = PaletaApp.of(context);
    return Semantics(
      liveRegion: true,
      label: 'Alertas de telemetria',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: palette.escuro ? .16 : .12),
          border: Border(
            bottom: BorderSide(color: color.withValues(alpha: .6)),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              critico ? Icons.error_outline : Icons.warning_amber_rounded,
              color: color,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final alerta in alertas)
                    Text(
                      alerta.mensagem,
                      style: TextStyle(
                        color: palette.texto,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaixaGravacao extends StatelessWidget {
  final String duration;
  final bool lit;
  final bool isDarkMode;
  final VoidCallback onStop;
  final VoidCallback onOpenFrames;

  const _FaixaGravacao({
    required this.duration,
    required this.lit,
    required this.isDarkMode,
    required this.onStop,
    required this.onOpenFrames,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 12),
      decoration: BoxDecoration(
        color: CoresAplicacao.red.withValues(alpha: isDarkMode ? .14 : .08),
        border: Border(
          bottom: BorderSide(
            color: CoresAplicacao.red.withValues(alpha: isDarkMode ? .5 : .35),
          ),
        ),
      ),
      child: Row(
        children: [
          PontoStatus(color: CoresAplicacao.red, lit: lit, glow: true),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'GRAVANDO • $duration',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.texto,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: .8,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onOpenFrames,
            icon: const Icon(Icons.list_alt, size: 16),
            label: const Text('Frames ao vivo'),
          ),
          IconButton(
            tooltip: 'Parar gravação',
            onPressed: onStop,
            color: CoresAplicacao.red,
            icon: const Icon(Icons.stop_circle_outlined),
          ),
        ],
      ),
    );
  }
}

class _DialogoDispositivosBle extends StatefulWidget {
  final Esp32BleClient client;

  const _DialogoDispositivosBle({required this.client});

  @override
  State<_DialogoDispositivosBle> createState() =>
      _DialogoDispositivosBleState();
}

class _DialogoDispositivosBleState extends State<_DialogoDispositivosBle> {
  final List<BleDevice> _devices = [];
  StreamSubscription<BleDevice>? _scanSubscription;
  Timer? _scanTimer;
  bool _scanning = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scanSubscription = widget.client.scanResults.listen(
      (device) {
        if (!mounted) return;
        final index = _devices.indexWhere(
          (item) => item.deviceId == device.deviceId,
        );
        setState(() {
          if (index == -1) {
            _devices.add(device);
          } else {
            _devices[index] = device;
          }
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Erro ao buscar dispositivos BLE: $error\n$stackTrace');
        if (mounted) setState(() => _error = error);
      },
    );
  }

  Future<void> _startScan() async {
    if (_scanning) return;
    setState(() {
      _scanning = true;
      _error = null;
      _devices.clear();
    });
    try {
      await widget.client.startScan();
      if (!kIsWeb && mounted) {
        _scanTimer = Timer(const Duration(seconds: 15), _stopScan);
      } else if (mounted) {
        setState(() => _scanning = false);
      }
    } catch (error, stackTrace) {
      debugPrint(
        'Não foi possível buscar dispositivos BLE: $error\n$stackTrace',
      );
      if (mounted) {
        setState(() {
          _scanning = false;
          _error = error;
        });
      }
    }
  }

  Future<void> _stopScan() async {
    _scanTimer?.cancel();
    _scanTimer = null;
    try {
      await widget.client.stopScan();
    } catch (error, stackTrace) {
      debugPrint('Não foi possível encerrar a busca BLE: $error\n$stackTrace');
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  bool _provavelEsp32(BleDevice device) {
    final name = (device.name ?? '').toUpperCase();
    return name.contains('CARN') || name.contains('ESP32');
  }

  Future<void> _selectDevice(BleDevice device) async {
    await _stopScan();
    if (mounted) Navigator.of(context).pop(device);
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    unawaited(_scanSubscription?.cancel());
    if (_scanning) unawaited(widget.client.stopScan());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AlertDialog(
      icon: Icon(Icons.bluetooth_searching, color: colorScheme.primary),
      title: const Text('Conectar ao ESP32'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              kIsWeb
                  ? 'No navegador, escolha o ESP32 na janela de dispositivos Bluetooth.'
                  : 'Ligue o ESP32 e inicie a busca por dispositivos BLE próximos.',
            ),
            const SizedBox(height: 12),
            if (_error != null) ...[
              Builder(
                builder: (context) {
                  final cancelled = MensagensErro.foiCancelado(_error!);
                  final color = colorScheme.error;
                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          cancelled
                              ? Icons.info_outline
                              : Icons.bluetooth_disabled,
                          color: color,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            MensagensErro.bluetooth(_error!),
                            style: TextStyle(color: color),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
            if (_scanning && _devices.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    LinearProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Procurando dispositivos próximos...'),
                  ],
                ),
              )
            else if (_devices.isNotEmpty)
              SizedBox(
                height: 260,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _devices.length,
                  itemBuilder: (context, index) {
                    final devices = [..._devices]
                      ..sort((x, y) {
                        final px = _provavelEsp32(x) ? 0 : 1;
                        final py = _provavelEsp32(y) ? 0 : 1;
                        if (px != py) return px.compareTo(py);
                        return (y.rssi ?? -999).compareTo(x.rssi ?? -999);
                      });
                    final device = devices[index];
                    final likely = _provavelEsp32(device);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      color: likely
                          ? colorScheme.primary.withValues(alpha: .08)
                          : null,
                      child: ListTile(
                        leading: Icon(
                          likely ? Icons.developer_board : Icons.bluetooth,
                          color: likely ? colorScheme.primary : null,
                        ),
                        title: Text(
                          device.name?.isNotEmpty == true
                              ? device.name!
                              : 'Dispositivo BLE',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          device.deviceId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: _IndicadorSinal(rssi: device.rssi),
                        onTap: () => _selectDevice(device),
                      ),
                    );
                  },
                ),
              )
            else if (!_scanning)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Nenhum dispositivo encontrado ainda.'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        if (_scanning && !kIsWeb)
          TextButton(onPressed: _stopScan, child: const Text('Parar busca')),
        FilledButton.icon(
          onPressed: _scanning ? null : _startScan,
          icon: const Icon(Icons.search),
          label: Text(_scanning ? 'Buscando...' : 'Buscar dispositivos'),
        ),
      ],
    );
  }
}

class _IndicadorSinal extends StatelessWidget {
  final int? rssi;

  const _IndicadorSinal({required this.rssi});

  @override
  Widget build(BuildContext context) {
    final value = rssi;
    if (value == null) return const SizedBox.shrink();
    final bars = value >= -60
        ? 4
        : value >= -70
        ? 3
        : value >= -80
        ? 2
        : 1;
    final color = bars >= 3
        ? CoresAplicacao.green
        : bars == 2
        ? CoresAplicacao.yellow
        : CoresAplicacao.red;
    return Tooltip(
      message: '$value dBm',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 4; i++)
            Container(
              width: 4,
              height: 6.0 + i * 4,
              margin: const EdgeInsets.only(left: 2),
              decoration: BoxDecoration(
                color: i < bars ? color : color.withValues(alpha: .2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

class CabecalhoPagina extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? badge;

  const CabecalhoPagina({
    super.key,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: PaletaApp.of(context).textoSuave,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        if (badge != null) ...[
          const SizedBox(width: 8),
          Flexible(child: badge!),
        ],
      ],
    );
  }
}

class SeloStatus extends StatelessWidget {
  final String text;
  final Color color;

  const SeloStatus({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        border: Border.all(color: color.withValues(alpha: .55)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: TextoRolante(
              text,
              estilo: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: .4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Recorte do botão do Modo Painel que termina na borda de cima da barra de abas.
class _AteABarraDeAbas extends CustomClipper<Rect> {
  const _AteABarraDeAbas(this.abaixo);

  /// Quanto o recorte passa da base do botão.
  final double abaixo;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-40, -40, size.width + 40, size.height + abaixo);

  @override
  bool shouldReclip(_AteABarraDeAbas oldClipper) => oldClipper.abaixo != abaixo;
}

/// Arrasto horizontal entre abas que não disputa gestos com o gráfico.
class _ArrastoEntreAbas extends HorizontalDragGestureRecognizer {
  _ArrastoEntreAbas({super.debugOwner});

  @override
  bool isPointerAllowed(PointerEvent event) =>
      !ZonaGestosProprios.contem(event.pointer) &&
      super.isPointerAllowed(event);
}
