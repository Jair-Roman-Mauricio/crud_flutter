import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Servicio de autenticación local.
/// 
/// Permite simular el registro e inicio de sesión de usuarios persistiendo
/// las credenciales y el estado de la sesión localmente a través de SharedPreferences.
class AuthService {
  AuthService._internal();

  /// Instancia única (Singleton)
  static final AuthService instance = AuthService._internal();

  static const String _kUsersKey = 'auth_users';
  static const String _kSessionKey = 'auth_logged_in_user';
  static const String _kOnboardingKey = 'auth_onboarding_completed';

  /// Obtiene los usuarios registrados: `{ email: password }`
  Future<Map<String, String>> _getRegisteredUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_kUsersKey);
    if (usersJson == null) return {};
    try {
      final Map<String, dynamic> decoded = jsonDecode(usersJson);
      return decoded.map((key, value) => MapEntry(key, value.toString()));
    } catch (_) {
      return {};
    }
  }

  /// Registra un nuevo usuario con email y contraseña.
  /// Retorna un String con el error si falla, o null si el registro es exitoso.
  Future<String?> registerUser(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return 'El email y la contraseña no pueden estar vacíos.';
    }

    final prefs = await SharedPreferences.getInstance();
    final users = await _getRegisteredUsers();

    if (users.containsKey(cleanEmail)) {
      return 'El correo electrónico ya está registrado.';
    }

    users[cleanEmail] = password;
    await prefs.setString(_kUsersKey, jsonEncode(users));
    return null;
  }

  /// Inicia sesión de un usuario con email y contraseña.
  /// Retorna un String con el error si falla, o null si el inicio de sesión es exitoso.
  Future<String?> loginUser(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return 'El email y la contraseña no pueden estar vacíos.';
    }

    final users = await _getRegisteredUsers();

    if (!users.containsKey(cleanEmail)) {
      return 'El usuario no está registrado.';
    }

    if (users[cleanEmail] != password) {
      return 'Contraseña incorrecta.';
    }

    // Guardar el email del usuario logueado en la sesión
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSessionKey, cleanEmail);
    return null;
  }

  /// Verifica si hay una sesión activa.
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final activeUser = prefs.getString(_kSessionKey);
    return activeUser != null && activeUser.isNotEmpty;
  }

  /// Obtiene el correo electrónico del usuario actualmente logueado.
  Future<String?> getLoggedUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kSessionKey);
  }

  /// Cierra la sesión activa.
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSessionKey);
  }

  /// Verifica si el onboarding (deslizador) ya fue completado.
  Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kOnboardingKey) ?? false;
  }

  /// Establece el estado del onboarding.
  Future<void> setOnboardingCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingKey, completed);
  }
}
