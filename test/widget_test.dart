// Prueba básica de humo: verifica que la app arranca y muestra la pantalla
// principal de control de gastos.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:crud/main.dart';

void main() {
  testWidgets('La app arranca y construye la pantalla principal',
      (tester) async {
    // Nota: sqflite requiere un dispositivo/emulador, por lo que en el entorno
    // de pruebas la lista queda en estado de carga. Aquí solo verificamos que
    // la app inicia correctamente.
    await initializeDateFormatting('es');
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
