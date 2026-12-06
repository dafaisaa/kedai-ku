import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'errors.dart';
import 'token_storage.dart';

class ApiClient {
  ApiClient({required this.tokens, http.Client? client})
    : _http = client ?? http.Client();

  final TokenStorage tokens;
  final http.Client _http;

  /// Dipanggil saat sesi tidak bisa dipulihkan. Diisi oleh AuthStore.
  void Function()? onSessionExpired;

  static const _timeout = Duration(seconds: 10);
  Future<bool>? _refreshing;

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      send('GET', path, query: query);

  Future<dynamic> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Map<String, String>? headers,
    bool auth = true,
  }) async {
    var res = await _raw(method, path, query, body, headers, auth);

    if (res.statusCode == 401 && auth) {
      // Token ditolak: coba perpanjang sekali, lalu ulangi permintaannya.
      final refreshed = await _tryRefresh();
      if (refreshed) {
        res = await _raw(method, path, query, body, headers, auth);
      }
      if (!refreshed || res.statusCode == 401) {
        await tokens.clearSession();
        onSessionExpired?.call();
        throw const SessionExpiredException();
      }
    }
    return _handle(res);
  }

  Future<http.Response> _raw(
    String method,
    String path,
    Map<String, String>? query,
    Object? body,
    Map<String, String>? headers,
    bool auth,
  ) async {
    final uri = Uri.parse('${AppConfig.supabaseUrl}$path')
        .replace(queryParameters: query);
    final h = <String, String>{
      'apikey': AppConfig.anonKey,
      'Content-Type': 'application/json',
      ...?headers,
    };
    if (auth) {
      final token = await tokens.accessToken;
      h['Authorization'] = 'Bearer ${token ?? AppConfig.anonKey}';
    }

    final request = http.Request(method, uri)..headers.addAll(h);
    if (body != null) request.body = jsonEncode(body);

    try {
      final streamed = await _http.send(request).timeout(_timeout);
      return await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const NoConnectionException();
    } on IOException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    }
  }

  dynamic _handle(http.Response res) {
    final code = res.statusCode;
    dynamic data;
    if (res.bodyBytes.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(res.bodyBytes));
      } catch (_) {
        data = null;
      }
    }
    if (code >= 200 && code < 300) return data;
    if (code >= 500) throw ServerException(code);
    throw RejectedException(_messageFrom(data, code), statusCode: code);
  }

  String _messageFrom(dynamic data, int code) {
    if (code == 403) return 'Anda tidak punya izin untuk tindakan ini.';
    String? raw;
    if (data is Map) {
      raw =
          (data['msg'] ??
                  data['message'] ??
                  data['error_description'] ??
                  data['error'])
              ?.toString();
    }
    if (raw == null || raw.isEmpty) return 'Permintaan ditolak (kode $code).';
    if (raw.contains('Invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (raw.contains('already registered')) return 'Email sudah terdaftar.';
    return raw;
  }

  /// Satu perpanjangan pada satu waktu.
  Future<bool> _tryRefresh() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<bool> _doRefresh() async {
    final refresh = await tokens.refreshToken;
    if (refresh == null) return false;

    try {
      final res = await _http
          .post(
            Uri.parse(
              '${AppConfig.supabaseUrl}/auth/v1/token?grant_type=refresh_token',
            ),
            headers: {
              'apikey': AppConfig.anonKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'refresh_token': refresh}),
          )
          .timeout(_timeout);

      if (res.statusCode >= 500) throw ServerException(res.statusCode);
      if (res.statusCode != 200) return false;

      final json =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      await tokens.saveSession(
        access: json['access_token'] as String,
        refresh: json['refresh_token'] as String,
      );
      return true;
    } on TimeoutException {
      // Gagal karena jaringan bukan berarti sesi berakhir.
      throw const NoConnectionException();
    } on IOException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    }
  }
}
