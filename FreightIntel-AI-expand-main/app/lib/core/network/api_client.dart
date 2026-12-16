import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// HTTP client lintas-platform (Android, iOS `.ipa`, & Web/Safari iOS PWA)
/// berbasis `package:http` menuju backend NestJS (`/api/v1`).
///
/// Menangani:
/// - Resolusi host otomatis: `127.0.0.1:4100` (desktop / iOS / `adb reverse`)
///   dan `10.0.2.2:4100` (Android emulator default bridge), atau URL server
///   kustom yang diatur lewat layar Login.
/// - Header `x-company-id` untuk isolasi multi-perusahaan (PRD BR-10).
/// - Timeout cepat (`1500ms`) agar saat peranti benar-benar offline (mis. HP
///   klien tanpa koneksi ke server), repository langsung jatuh ke data
///   fallback tanpa jeda panjang.
class ApiClient {
  ApiClient._();
  static final instance = ApiClient._();

  static const _candidates = <String>[
    'http://127.0.0.1:4100/api/v1',
    'http://10.0.2.2:4100/api/v1',
  ];

  String? _resolvedBase;
  String? accessToken;
  String? refreshToken;
  String? companyId;
  final _secureStorage = const FlutterSecureStorage();
  bool lastCallOnline = false;
  int lastCallStatusCode = 0;

  String get currentBaseUrl => _resolvedBase ?? _candidates.first;

  void setCustomBaseUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) {
      _resolvedBase = null;
      return;
    }
    var normalized =
        trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
    final uri = Uri.tryParse(normalized);
    if (uri == null || !uri.hasScheme || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      return;
    }
    if (kReleaseMode && uri.scheme != 'https') {
      return;
    }
    if (!normalized.endsWith('/api/v1')) {
      normalized = '$normalized/api/v1';
    }
    _resolvedBase = normalized;
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _request('GET', path, query: query);

  /// Unduh berkas biner (mis. laporan PDF/XLSX) memakai sesi yang sama.
  /// Mengembalikan null bila server tidak terjangkau atau menolak akses.
  Future<Uint8List?> download(String path, {Map<String, String>? query}) async {
    final bases = _resolvedBase != null
        ? <String>[_resolvedBase!, ..._candidates.where((c) => c != _resolvedBase)]
        : _candidates;
    final headers = <String, String>{
      if (companyId != null && companyId!.isNotEmpty) 'x-company-id': companyId!,
      if (accessToken != null && accessToken!.isNotEmpty)
        'Authorization': 'Bearer $accessToken',
    };
    for (final base in bases) {
      try {
        final uri = Uri.parse('$base$path').replace(queryParameters: query);
        // Unduhan berkas butuh waktu lebih dari timeout 1500ms permintaan JSON.
        final res = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 20));
        lastCallOnline = res.statusCode != 0;
        lastCallStatusCode = res.statusCode;
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          _resolvedBase ??= base;
          return res.bodyBytes;
        }
        if (res.statusCode == 403) {
          throw const ApiForbiddenException(403);
        }
        return null; // 401 tidak perlu dicoba ke host lain
      } catch (error) {
        if (error is ApiForbiddenException) rethrow;
        continue;
      }
    }
    lastCallOnline = false;
    return null;
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      _request('POST', path, body: body);

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) =>
      _request('PATCH', path, body: body);

  Future<Map<String, dynamic>?> login(String email, String password) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty || password.isEmpty) return null;

    accessToken = null;
    refreshToken = null;
    companyId = null;

    final res = await post('/auth/login', body: {
      'email': normalizedEmail,
      'password': password,
    });
    if (res is Map<String, dynamic>) {
      accessToken = res['accessToken'] as String?;
      refreshToken = res['refreshToken'] as String?;
      final user = res['user'];
      if (user is Map<String, dynamic>) {
        final company = user['company'];
        companyId = company is Map<String, dynamic>
            ? company['id'] as String?
            : user['companyId'] as String?;
      }
      await _persistSession();
      return res;
    }
    return null;
  }

  Future<void> _persistSession() async {
    await _secureStorage.write(key: 'freightintel_access_token', value: accessToken);
    await _secureStorage.write(key: 'freightintel_refresh_token', value: refreshToken);
    await _secureStorage.write(key: 'freightintel_company_id', value: companyId);
  }

  Future<void> restoreSession() async {
    accessToken = await _secureStorage.read(key: 'freightintel_access_token');
    refreshToken = await _secureStorage.read(key: 'freightintel_refresh_token');
    companyId = await _secureStorage.read(key: 'freightintel_company_id');
  }

  Future<bool> refreshSession() async {
    if (refreshToken == null || refreshToken!.isEmpty) return false;
    final res = await post('/auth/refresh', body: {'refreshToken': refreshToken});
    if (res is! Map<String, dynamic>) return false;
    accessToken = res['accessToken'] as String?;
    refreshToken = res['refreshToken'] as String?;
    await _persistSession();
    return accessToken != null;
  }

  Future<void> logout() async {
    accessToken = null;
    refreshToken = null;
    companyId = null;
    await _secureStorage.deleteAll();
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final bases = _resolvedBase != null
        ? <String>[
            _resolvedBase!,
            ..._candidates.where((c) => c != _resolvedBase),
          ]
        : _candidates;

    final headers = <String, String>{
      'Accept': 'application/json',
      if (companyId != null && companyId!.isNotEmpty)
        'x-company-id': companyId!,
      if (accessToken != null && accessToken!.isNotEmpty)
        'Authorization': 'Bearer $accessToken',
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
    };
    final encodedBody = body != null ? jsonEncode(body) : null;

    for (final base in bases) {
      try {
        var uri = Uri.parse('$base$path');
        if (query != null && query.isNotEmpty) {
          uri = uri.replace(queryParameters: query);
        }
        const timeout = Duration(milliseconds: 1500);
        final http.Response res = switch (method) {
          'POST' => await http
              .post(uri, headers: headers, body: encodedBody)
              .timeout(timeout),
          'PATCH' => await http
              .patch(uri, headers: headers, body: encodedBody)
              .timeout(timeout),
          _ => await http.get(uri, headers: headers).timeout(timeout),
        };
        lastCallOnline = true;
        lastCallStatusCode = res.statusCode;
        if (res.statusCode >= 200 && res.statusCode < 300) {
          _resolvedBase = base;
          final text = utf8.decode(res.bodyBytes);
          return text.isEmpty ? null : jsonDecode(text);
        }
        if (res.statusCode == 403) {
          throw const ApiForbiddenException(403);
        }
      } catch (error) {
        if (error is ApiForbiddenException) rethrow;
        continue;
      }
    }
    lastCallOnline = false;
    lastCallStatusCode = 0;
    return null;
  }
}

class ApiForbiddenException implements Exception {
  final int statusCode;
  const ApiForbiddenException(this.statusCode);

  @override
  String toString() => 'Anda tidak memiliki akses ke modul ini.';
}
