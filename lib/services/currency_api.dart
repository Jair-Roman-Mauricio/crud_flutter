import 'dart:convert';
import 'package:http/http.dart' as http;

/// Servicio de conexión con una API externa de tipos de cambio.
///
/// Usa la API pública y gratuita de ExchangeRate-API (open.er-api.com),
/// que entrega tasas de cambio diarias. No requiere API key y soporta el
/// Sol peruano (PEN), a diferencia de otras APIs basadas solo en el BCE.
///
/// Endpoint usado:
///   GET https://open.er-api.com/v6/latest/PEN
///
/// Implementa el patrón Singleton para reutilizar el cliente HTTP.
class CurrencyApi {
  CurrencyApi._internal();

  /// Instancia única (Singleton).
  static final CurrencyApi instance = CurrencyApi._internal();

  static const String _host = 'open.er-api.com';

  /// Moneda base de la aplicación (en la que se registran los gastos).
  static const String baseCurrency = 'PEN';

  /// Monedas a las que se puede convertir.
  static const List<String> targets = ['USD', 'EUR', 'GBP', 'BRL', 'CLP'];

  /// Obtiene las tasas de cambio actuales desde [baseCurrency].
  ///
  /// Devuelve un mapa, por ejemplo: { 'USD': 0.27, 'EUR': 0.25, ... }
  /// Lanza una excepción si la petición falla.
  Future<Map<String, double>> fetchRates() async {
    final uri = Uri.https(_host, '/v6/latest/$baseCurrency');

    final response = await http.get(uri).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
        'Error al consultar la API de cambio (${response.statusCode})',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (data['result'] != 'success') {
      throw Exception('La API devolvió un error: ${data['error-type']}');
    }

    final rates = (data['rates'] as Map<String, dynamic>);

    // Filtramos solo las monedas que nos interesan mostrar.
    final result = <String, double>{};
    for (final symbol in targets) {
      final value = rates[symbol];
      if (value != null) {
        result[symbol] = (value as num).toDouble();
      }
    }
    return result;
  }

  /// Convierte un [amount] expresado en [baseCurrency] a la [currency] dada,
  /// realizando una consulta directa a la API.
  Future<double> convert(double amount, String currency) async {
    final rates = await fetchRates();
    final rate = rates[currency];
    if (rate == null) {
      throw Exception('Moneda no soportada: $currency');
    }
    return amount * rate;
  }
}
