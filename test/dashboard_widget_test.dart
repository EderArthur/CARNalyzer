import 'dart:io';

import 'package:carnalyzer/main.dart';
import 'package:carnalyzer/models/dashboard_config.dart';
import 'package:carnalyzer/models/frame_can.dart';
import 'package:carnalyzer/services/dashboard_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'expert can search the DBC and create, edit and remove a live chart',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = DashboardController();
      await controller.initialize(
        load: () async =>
            File('assets/dbc/vehicle.catalog.json').readAsStringSync(),
      );
      controller.setMode(DashboardMode.expert);
      // Começa sem os cartões padrão do Expert.
      for (final c in [...controller.cards]) {
        controller.removeCard(c.id);
      }
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ConfigurableTelemetryDashboard(
                  controller: controller,
                  isDarkMode: false,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'VITESSE_VEHICULE_ROUES');
      await tester.pump();
      await tester.tap(find.widgetWithText(ListTile, 'VITESSE_VEHICULE_ROUES'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Velocidade das rodas',
      );
      await tester.tap(find.text('Valor numérico'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gráfico').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(3), '180');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(controller.cards.single.display, DashboardDisplay.chart);
      controller.ingestFrame(
        FrameCan(
          logId: 0,
          capturedAt: DateTime.now().toUtc(),
          canId: 909,
          extended: false,
          remoteRequest: false,
          dlc: 8,
          dataHex: '14D834D7A4C21500',
          rawPayload: '{}',
        ),
        simulation: false,
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('53.36 km/h'), findsOneWidget);
      await tester.tap(find.byTooltip('Configurar Velocidade das rodas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(3), '0');
      await tester.tap(find.text('Salvar'));
      await tester.pump();
      expect(find.text('Deve ser maior que o mínimo'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Configurar Velocidade das rodas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remover'));
      await tester.pumpAndSettle();
      expect(controller.cards, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );
}
