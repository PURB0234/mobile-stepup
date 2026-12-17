import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/user.dart';
import 'api_service.dart';

class AuthService {
  AuthService({ApiService? api, FlutterSecureStorage? storage})
      : _api = api ?? ApiService(),
        _storage = storage ?? const FlutterSecureStorage();

  static const String _tokenKey = 'stepup_auth_token';

  final ApiService _api;

  ApiService get api => _api;
  final FlutterSecureStorage _storage;

  Future<AppUser?> restoreSession() async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) return null;

    _api.token = token;
    try {
      final response = await _api.get('me', authenticated: true);
      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException('Format profil dari server tidak sesuai.');
      }
      return AppUser.fromJson(data);
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await _clearToken();
        return null;
      }
      rethrow;
    }
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final response = await _api.post('login', body: {
      'email': email.trim(),
      'password': password,
    });
    return _saveAuthResponse(response);
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _api.post('register', body: {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
    return _saveAuthResponse(response);
  }

  Future<AppUser> _saveAuthResponse(Map<String, dynamic> response) async {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Format autentikasi dari server tidak sesuai.');
    }

    final token = data['token']?.toString();
    final userJson = data['user'];
    if (token == null || token.isEmpty || userJson is! Map<String, dynamic>) {
      throw const ApiException('Token atau data pengguna tidak ditemukan pada respons server.');
    }

    await _storage.write(key: _tokenKey, value: token);
    _api.token = token;
    return AppUser.fromJson(userJson);
  }

  Future<void> logout() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      if (token != null && token.isNotEmpty) {
        _api.token = token;
        await _api.post('logout', authenticated: true);
      }
    } finally {
      await _clearToken();
    }
  }

  Future<void> _clearToken() async {
    _api.token = null;
    await _storage.delete(key: _tokenKey);
  }
}
