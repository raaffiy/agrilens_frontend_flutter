import 'dart:convert';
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
  String _token = '';
  VoidCallback? onUnauthorized;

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
    final res = await http.get(_buildUri(path), headers: _headers(isJson: false)).timeout(
      const Duration(seconds: 45),
    );
    return _processResponse(res, path);
  }

  Future<dynamic> postJson(String path, [Map<String, dynamic>? body]) async {
    final res = await http
        .post(
          _buildUri(path),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 60));
    return _processResponse(res, path);
  }

  Future<dynamic> putJson(String path, [Map<String, dynamic>? body]) async {
    final res = await http
        .put(
          _buildUri(path),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 45));
    return _processResponse(res, path);
  }

  Future<dynamic> patchJson(String path, [Map<String, dynamic>? body]) async {
    final res = await http
        .patch(
          _buildUri(path),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 45));
    return _processResponse(res, path);
  }

  Future<dynamic> delete(String path) async {
    final res = await http.delete(_buildUri(path), headers: _headers(isJson: false)).timeout(
      const Duration(seconds: 45),
    );
    return _processResponse(res, path);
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

    final streamed = await req.send().timeout(const Duration(seconds: 60));
    final res = await http.Response.fromStream(streamed);
    return _processResponse(res, path);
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

