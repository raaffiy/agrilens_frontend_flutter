import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final dynamic data;

  ApiException(this.message, {this.statusCode = 0, this.data});

  @override
  String toString() => message;
}

class ApiClient {
  final http.Client _client;
  String _token = '';
  VoidCallback? onUnauthorized;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  void setToken(String token) {
    _token = token;
  }

  Uri _buildUri(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Uri.parse(path);
    }
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('${AppConfig.apiBaseUrl}$normalized');
  }

  Map<String, String> _headers({bool isJson = true}) {
    return {
      'Accept': 'application/json',
      if (isJson) 'Content-Type': 'application/json',
      if (_token.isNotEmpty) 'Authorization': 'Bearer $_token',
    };
  }

  Future<dynamic> get(String path) async {
    return _sendRequest(
      () => _client.get(_buildUri(path), headers: _headers(isJson: false)).timeout(
            const Duration(seconds: 45),
          ),
      path,
    );
  }

  Future<dynamic> postJson(String path, [Map<String, dynamic>? body]) async {
    return _sendRequest(
      () => _client
          .post(
            _buildUri(path),
            headers: _headers(),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 60)),
      path,
    );
  }

  Future<dynamic> putJson(String path, [Map<String, dynamic>? body]) async {
    return _sendRequest(
      () => _client
          .put(
            _buildUri(path),
            headers: _headers(),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 45)),
      path,
    );
  }

  Future<dynamic> patchJson(String path, [Map<String, dynamic>? body]) async {
    return _sendRequest(
      () => _client
          .patch(
            _buildUri(path),
            headers: _headers(),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 45)),
      path,
    );
  }

  Future<dynamic> delete(String path) async {
    return _sendRequest(
      () => _client.delete(_buildUri(path), headers: _headers(isJson: false)).timeout(
            const Duration(seconds: 45),
          ),
      path,
    );
  }

  Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    List<MapEntry<String, String>>? listFields,
    Map<String, String>? filePaths,
    String methodOverride = '',
  }) async {
    final req = http.MultipartRequest('POST', _buildUri(path));
    req.headers.addAll(_headers(isJson: false));

    if (methodOverride.isNotEmpty) {
      req.fields['_method'] = methodOverride;
    }
    req.fields.addAll(fields);

    if (listFields != null) {
      for (final entry in listFields) {
        req.files.add(http.MultipartFile.fromString(entry.key, entry.value));
      }
    }

    if (filePaths != null) {
      for (final entry in filePaths.entries) {
        if (entry.value.isNotEmpty) {
          req.files.add(await http.MultipartFile.fromPath(entry.key, entry.value));
        }
      }
    }

    return _sendRequest(
      () async {
        final streamed = await _client.send(req).timeout(const Duration(seconds: 60));
        return http.Response.fromStream(streamed);
      },
      path,
    );
  }

  Future<dynamic> _sendRequest(Future<http.Response> Function() requestFn, String path) async {
    try {
      final res = await requestFn();
      return _processResponse(res, path);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('Koneksi ke server timeout. Silakan coba lagi.');
    } on SocketException {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet Anda.');
    } on http.ClientException {
      throw ApiException('Gagal menghubungi server. Periksa koneksi internet Anda.');
    }
  }

  dynamic _processResponse(http.Response res, String path) {
    dynamic decoded;
    try {
      decoded = res.body.isNotEmpty ? jsonDecode(res.body) : null;
    } catch (_) {
      decoded = null;
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (res.statusCode == 401 && !path.endsWith('/api/login') && !path.endsWith('/api/register')) {
        onUnauthorized?.call();
      }
      String? validationMsg;
      if (decoded is Map && decoded['errors'] is Map) {
        final errorsMap = decoded['errors'] as Map;
        for (final val in errorsMap.values) {
          if (val is List && val.isNotEmpty) {
            validationMsg = val.first.toString();
            break;
          }
        }
      }
      final msg = validationMsg ??
          (decoded is Map ? (decoded['message'] ?? decoded['error'])?.toString() : null) ??
          'Request gagal (${res.statusCode})';
      throw ApiException(msg, statusCode: res.statusCode, data: decoded);
    }

    return decoded;
  }
}

