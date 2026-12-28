import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;
  String? _token;

  set token(String? value) => _token = value;

  Uri _uri(String endpoint) {
    final base = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    final path = endpoint.startsWith('/') ? endpoint.substring(1) : endpoint;
    return Uri.parse('$base/$path');
  }

  Map<String, String> _headers({bool authenticated = false}) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (authenticated && _token != null) 'Authorization': 'Bearer $_token',
  };

  Future<Map<String, dynamic>> get(String endpoint, {bool authenticated = false}) =>
      _send(_client.get(_uri(endpoint), headers: _headers(authenticated: authenticated)));

  Future<Map<String, dynamic>> post(String endpoint, {
    Map<String, dynamic> body = const {},
    bool authenticated = false,
  }) => _send(_client.post(_uri(endpoint),
      headers: _headers(authenticated: authenticated), body: jsonEncode(body)));

  Future<Map<String, dynamic>> put(String endpoint, {
    Map<String, dynamic> body = const {},
    bool authenticated = false,
  }) => _send(_client.put(_uri(endpoint),
      headers: _headers(authenticated: authenticated), body: jsonEncode(body)));

  Future<Map<String, dynamic>> delete(String endpoint, {bool authenticated = false}) =>
      _send(_client.delete(_uri(endpoint), headers: _headers(authenticated: authenticated)));

  Future<Map<String, dynamic>> postMultipart(
    String endpoint, {
    required Map<String, String> fields,
    String? filePath,
    String fileField = 'gambar',
    bool authenticated = false,
    String? methodOverride,
  }) async {
    final request = http.MultipartRequest('POST', _uri(endpoint));
    request.headers['Accept'] = 'application/json';
    if (authenticated && _token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.fields.addAll(fields);
    if (methodOverride != null) request.fields['_method'] = methodOverride;
    if (filePath != null && filePath.isNotEmpty) {
      request.files.add(await http.MultipartFile.fromPath(fileField, filePath));
    }
    final streamed = await request.send().timeout(ApiConfig.requestTimeout);
    return _send(http.Response.fromStream(streamed));
  }

  Future<Map<String, dynamic>> _send(Future<http.Response> request) async {
    try {
      final response = await request.timeout(ApiConfig.requestTimeout);
      dynamic decoded;
      try {
        decoded = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
      } on FormatException {
        throw ApiException('Respons server tidak valid.', statusCode: response.statusCode);
      }
      final data = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{'data': decoded};
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(_messageFrom(data, response.statusCode), statusCode: response.statusCode);
      }
      return data;
    } on TimeoutException {
      throw const ApiException('Koneksi ke server timeout. Coba lagi.');
    } on http.ClientException {
      throw const ApiException('Tidak dapat terhubung ke server. Periksa server Laravel dan alamat API.');
    }
  }

  String _messageFrom(Map<String, dynamic> data, int statusCode) {
    final message = data['message']?.toString();
    if (message != null && message.isNotEmpty) return message;
    final errors = data['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
      return first.toString();
    }
    if (statusCode == 401) return 'Sesi tidak valid. Silakan login kembali.';
    if (statusCode == 403) return 'Akses ditolak.';
    return 'Terjadi kesalahan pada server ($statusCode).';
  }

  void dispose() => _client.close();
}
