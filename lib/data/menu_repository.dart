import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/api_client.dart';
import '../core/errors.dart';
import '../core/local_db.dart';
import '../features/menu/menu.dart';

/// Server lebih dulu, cache lokal sebagai cadangan.
class MenuRepository extends ChangeNotifier {
  MenuRepository({required this.api, required this.db});

  final ApiClient api;
  final LocalDb db;

  List<Menu> _menus = [];
  bool loading = false;
  bool fromCache = false;
  DateTime? lastSync;
  Object? error;

  static const _uuid = Uuid();

  List<Menu> get menus => List.unmodifiable(_menus);

  List<String> categories() => _menus.map((m) => m.category).toSet().toList();

  List<Menu> byCategory(String category) =>
      _menus.where((m) => m.category == category).toList();

  /// Dipanggil saat aplikasi dibuka, agar ada yang tampil sebelum jaringan menjawab.
  Future<void> loadCache() async {
    _menus = await db.readMenu();
    lastSync = await db.menuSyncedAt();
    fromCache = _menus.isNotEmpty;
    notifyListeners();
  }

  /// Ambil dari server. Jika gagal, menu terakhir tetap tampil dan [error] berisi alasannya.
  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await api.get(
        '/rest/v1/menu',
        query: {'select': '*,menu_variants(*)', 'order': 'category,name'},
      );
      final fresh = (data as List)
          .map((j) => Menu.fromJson(j as Map<String, dynamic>))
          .toList();
      await db.replaceMenu(fresh);
      _menus = fresh;
      fromCache = false;
      lastSync = DateTime.now();
    } on AppException catch (e) {
      error = e;
      if (_menus.isEmpty) _menus = await db.readMenu();
      fromCache = _menus.isNotEmpty;
      lastSync = await db.menuSyncedAt();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  // ---- khusus pemilik (server menolak untuk pembeli lewat RLS) ----

  Future<void> create({
    required String name,
    required String category,
    required int price,
    required bool available,
  }) async {
    await api.send(
      'POST',
      '/rest/v1/menu',
      query: {'on_conflict': 'id'},
      headers: {'Prefer': 'resolution=ignore-duplicates,return=minimal'},
      body: {
        'id': _uuid.v4(),
        'name': name,
        'category': category,
        'price': price,
        'available': available,
      },
    );
    await load();
  }

  Future<void> update(
    String id, {
    required String name,
    required String category,
    required int price,
    required bool available,
  }) async {
    final res = await api.send(
      'PATCH',
      '/rest/v1/menu',
      query: {'id': 'eq.$id'},
      headers: {'Prefer': 'return=representation'},
      body: {
        'name': name,
        'category': category,
        'price': price,
        'available': available,
      },
    );
    _ensureChanged(res);
    await load();
  }

  Future<void> delete(String id) async {
    final res = await api.send(
      'DELETE',
      '/rest/v1/menu',
      query: {'id': 'eq.$id'},
      headers: {'Prefer': 'return=representation'},
    );
    _ensureChanged(res);
    await load();
  }

  /// RLS menjawab 200 dengan daftar kosong jika barisnya disembunyikan.
  /// Tanpa pengecekan ini, penolakan akan tampak seperti berhasil.
  void _ensureChanged(dynamic res) {
    if (res is List && res.isEmpty) {
      throw const RejectedException(
        'Tidak ada data yang berubah. Anda mungkin tidak berhak mengubahnya.',
      );
    }
  }
}
