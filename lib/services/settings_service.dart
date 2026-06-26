import 'package:shared_preferences/shared_preferences.dart';

/// Servicio para guardar preferencias del usuario (almacenamiento local
/// clave-valor con shared_preferences).
///
/// Aquí persistimos el límite mensual de gasto que define el usuario.
/// Implementa el patrón Singleton.
class SettingsService {
  SettingsService._internal();

  /// Instancia única (Singleton).
  static final SettingsService instance = SettingsService._internal();

  static const String _kMonthlyLimit = 'monthly_limit';

  /// Lee el límite mensual configurado. Devuelve 0 si no se ha definido.
  Future<double> getMonthlyLimit() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_kMonthlyLimit) ?? 0.0;
  }

  /// Guarda el límite mensual de gasto.
  Future<void> setMonthlyLimit(double limit) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kMonthlyLimit, limit);
  }
}
