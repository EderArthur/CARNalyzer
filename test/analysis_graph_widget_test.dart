import 'dart:io';

import 'package:carnalyzer/main.dart';
import 'package:carnalyzer/models/dashboard_config.dart';
import 'package:carnalyzer/models/esp32_telemetry.dart';
import 'package:carnalyzer/presentation/log_import_panel.dart';
import 'package:carnalyzer/services/dashboard_controller.dart';
import 'package:carnalyzer/services/log_analysis_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<DashboardController> dashboard() async {
  final controller = DashboardController();
  await controller.initialize(
    load: () async =>
        File('assets/dbc/vehicle.catalog.json').readAsStringSync(),
  );
  controller.setMode(DashboardMode.expert);
  controller.setExpertGraph(true);
  controller.addPlotSignal('520:0:REGIME_MOTEUR');
  controller.ingestTelemetry(
    const Esp32Telemetry(
      speedKmh: 70,
      rpm: 2000,
      odometerKm: 100,
      coolantTempC: 90,
      batteryVoltage: 14,
    ),
    simulation: true,
  );
  return controller;
}

void main() {
  testWidgets(
    'opening an external file shows progress, file details and routes to analysis',
    (tester) async {
      final analysis = LogAnalysisController();
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LogImportPanel(
              controller: analysis,
              onPick: () => analysis.openBytes(
                File('test/fixtures/external_reference.blf').readAsBytesSync(),
                'external.blf',
              ),
              onOpened: () => opened = true,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir ASC / BLF'));
      await tester.pumpAndSettle();
      expect(opened, isTrue);
      expect(find.text('external.blf'), findsOneWidget);
      expect(find.text('Analisar gráficos'), findsOneWidget);
      await tester.tap(find.text('Ver frames'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '38D');
      await tester.tap(find.byTooltip('Filtrar frames'));
      await tester.pumpAndSettle();
      expect(find.textContaining('0x38D'), findsWidgets);
      await tester.tap(find.byTooltip('Limpar filtro'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Fechar frames'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fechar arquivo'));
      await tester.pumpAndSettle();
      expect(analysis.log, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      analysis.dispose();
    },
  );

  testWidgets(
    'mobile expert graph compares signals, zooms, measures, preserves channel time and isolates live data',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = await dashboard();
      final analysis = LogAnalysisController();
      await tester.runAsync(
        () => analysis.openBytes(
          File('test/fixtures/external_reference.blf').readAsBytesSync(),
          'external.blf',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ConfigurableTelemetryDashboard(
                  controller: controller,
                  isDarkMode: false,
                  analysis: analysis,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('external.blf'), findsOneWidget);
      expect(controller.reading('metric:speedKmh')?.value, 70);
      await tester.ensureVisible(
        find.byKey(const ValueKey('signal-graph-canvas')),
      );
      await tester.tap(find.byKey(const ValueKey('signal-graph-canvas')));
      await tester.pumpAndSettle();
      expect(analysis.cursorSeconds, isNotNull);
      expect(
        analysis.cursorValues['909:0:VITESSE_VEHICULE_ROUES']?.value,
        isNotNull,
      );
      await tester.ensureVisible(find.byTooltip('Ampliar tempo'));
      await tester.tap(find.byTooltip('Ampliar tempo'));
      await tester.pumpAndSettle();
      final span = analysis.savedView!.end - analysis.savedView!.start;
      expect(span, lessThan(analysis.log!.duration));
      await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CAN 2').last);
      await tester.pumpAndSettle();
      expect(analysis.channel, 2);
      expect(
        analysis.savedView!.end - analysis.savedView!.start,
        closeTo(span, 0.001),
      );
      await tester.ensureVisible(find.byType(Checkbox).first);
      await tester.tap(find.byType(Checkbox).first);
      await tester.pump();
      expect(
        tester.widget<Checkbox>(find.byType(Checkbox).first).value,
        isFalse,
      );
      await tester.ensureVisible(find.byType(DropdownButtonFormField<bool>));
      await tester.tap(find.byType(DropdownButtonFormField<bool>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ao vivo / simulação').last);
      await tester.pumpAndSettle();
      expect(analysis.useFile, isFalse);
      expect(controller.reading('metric:speedKmh')?.value, 70);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      analysis.dispose();
    },
  );
}
