import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static SharedPreferences? _prefs;

  /// Inicializa o SharedPreferences (chame no main.dart)
  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// Salva a sessão do usuário logado
  static Future<void> saveUserSession({
    required String userId,
    required String tipoUsuario,
    required String nome,
    required String email,
  }) async {
    await _prefs?.setString('userId', userId);
    await _prefs?.setString('tipoUsuario', tipoUsuario);
    await _prefs?.setString('nome', nome);
    await _prefs?.setString('email', email);
  }

  /// Retorna dados da sessão atual ou null se não houver login ativo
  static Future<Map<String, String>?> getUserSession() async {
    if (_prefs == null) {
      await init();
    }

    final userId = _prefs?.getString('userId');
    if (userId == null) return null;

    return {
      'userId': userId,
      'tipoUsuario': _prefs?.getString('tipoUsuario') ?? '',
      'nome': _prefs?.getString('nome') ?? '',
      'email': _prefs?.getString('email') ?? '',
    };
  }

  /// Remove dados de sessão
  static Future<void> clearSession() async {
    await _prefs?.clear();
  }
}
