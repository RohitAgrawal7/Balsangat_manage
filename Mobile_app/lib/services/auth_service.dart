import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _tokenKey = 'sm_auth_token';
  static const _userKey = 'sm_auth_user';
  static const _expKey = 'sm_auth_expires';

  String? _token;
  String? _username;
  bool _ready = false;

  String? get token => _token;
  String? get username => _username;
  bool get ready => _ready;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final username = prefs.getString(_userKey);
    final exp = prefs.getString(_expKey);

    if (token == null || exp == null) {
      _token = null;
      _username = null;
    } else {
      final expiresAt = DateTime.tryParse(exp);
      if (expiresAt == null || DateTime.now().isAfter(expiresAt)) {
        await prefs.remove(_tokenKey);
        await prefs.remove(_userKey);
        await prefs.remove(_expKey);
        _token = null;
        _username = null;
      } else {
        _token = token;
        _username = username;
      }
    }

    ApiClient.instance.setAuthToken(_token);
    _ready = true;
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    final result = await ApiClient.instance.login(username.trim(), password);
    final token = result['token'] as String;
    final expiresAt = result['expiresAt'] as String;
    final user = result['username'] as String? ?? username.trim();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, user);
    await prefs.setString(_expKey, expiresAt);

    _token = token;
    _username = user;
    ApiClient.instance.setAuthToken(token);
    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    await prefs.remove(_expKey);
    _token = null;
    _username = null;
    ApiClient.instance.setAuthToken(null);
    notifyListeners();
  }

  /// Called when API returns 401.
  Future<void> handleUnauthorized() async {
    if (!isAuthenticated) return;
    await logout();
  }

  @visibleForTesting
  void clearForTest() {
    _token = null;
    _username = null;
    _ready = true;
    ApiClient.instance.setAuthToken(null);
  }
}
