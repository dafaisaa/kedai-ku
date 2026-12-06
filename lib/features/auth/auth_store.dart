import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../core/errors.dart';
import '../../core/token_storage.dart';

enum AuthStatus { unknown, signedOut, signedIn }

class AuthStore extends ChangeNotifier {
  AuthStore({required this.api, required this.tokens}) {
    api.onSessionExpired = _handleExpired;
  }

  final ApiClient api;
  final TokenStorage tokens;

  AuthStatus status = AuthStatus.unknown;
  String? userId;
  String? email;
  String? role; // 'buyer' atau 'owner', ditentukan server

  /// true jika pengguna keluar karena sesinya berakhir, bukan keluar sendiri.
  bool sessionExpired = false;

  bool get isOwner => role == 'owner';

  /// Dipanggil saat aplikasi dibuka: pulihkan sesi dari penyimpanan aman.
  Future<void> restore() async {
    final access = await tokens.accessToken;
    if (access == null) {
      status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }
    userId = await tokens.userId;
    email = await tokens.email;
    role = await tokens.role ?? 'buyer';
    status = AuthStatus.signedIn;
    notifyListeners();
    unawaited(_refreshRole());
  }

  Future<void> signIn(String email, String password) async {
    final json = await api.send(
      'POST',
      '/auth/v1/token',
      query: {'grant_type': 'password'},
      body: {'email': email, 'password': password},
      auth: false,
    );
    await _startSession(json as Map<String, dynamic>);
  }

  Future<void> signUp(String email, String password) async {
    final json = await api.send(
      'POST',
      '/auth/v1/signup',
      body: {'email': email, 'password': password},
      auth: false,
    );
    if (json is Map<String, dynamic> && json['access_token'] != null) {
      await _startSession(json);
    } else {
      throw const RejectedException(
        'Pendaftaran berhasil, tetapi email perlu dikonfirmasi. '
        'Cek email Anda, lalu masuk.',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await api.send('POST', '/auth/v1/logout');
    } catch (_) {
      // Keluar tetap berjalan di perangkat walau server tidak terjangkau.
    }
    await tokens.clearSession();
    userId = null;
    email = null;
    role = null;
    sessionExpired = false;
    status = AuthStatus.signedOut;
    notifyListeners();
  }

  Future<void> _startSession(Map<String, dynamic> json) async {
    final user = json['user'] as Map<String, dynamic>;
    final id = user['id'] as String;
    await tokens.saveSession(
      access: json['access_token'] as String,
      refresh: json['refresh_token'] as String,
      userId: id,
      email: user['email'] as String?,
    );
    try {
      final r = await _fetchRole(id);
      await tokens.saveRole(r);
      role = r;
    } catch (_) {
      await tokens.clearSession();
      rethrow;
    }
    userId = id;
    email = user['email'] as String?;
    sessionExpired = false;
    status = AuthStatus.signedIn;
    notifyListeners();
  }

  Future<String> _fetchRole(String id) async {
    final rows = await api.get(
      '/rest/v1/profiles',
      query: {'id': 'eq.$id', 'select': 'role'},
    );
    if (rows is List && rows.isNotEmpty) {
      return (rows.first as Map<String, dynamic>)['role'] as String;
    }
    return 'buyer';
  }

  Future<void> _refreshRole() async {
    final id = userId;
    if (id == null) return;
    try {
      final r = await _fetchRole(id);
      await tokens.saveRole(r);
      if (r != role) {
        role = r;
        notifyListeners();
      }
    } catch (_) {
      // Offline: pakai peran yang tersimpan.
    }
  }

  void _handleExpired() {
    userId = null;
    email = null;
    role = null;
    sessionExpired = true;
    status = AuthStatus.signedOut;
    notifyListeners();
  }
}
