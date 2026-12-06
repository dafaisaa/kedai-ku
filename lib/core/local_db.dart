import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../features/menu/menu.dart';
import '../features/orders/order.dart';

class LocalDb {
  LocalDb._(this._db);
  final Database _db;

  static Future<LocalDb> open() async {
    final path = p.join(await getDatabasesPath(), 'kedai_ku.db');
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE menu_cache (id TEXT PRIMARY KEY, json TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE orders ('
          'id TEXT PRIMARY KEY, '
          'user_id TEXT NOT NULL, '
          'json TEXT NOT NULL, '
          'sync_state INTEGER NOT NULL, '
          'sync_error TEXT, '
          'created_at TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
      },
    );
    return LocalDb._(db);
  }

  // ---- menu ----

  Future<void> replaceMenu(List<Menu> menus) async {
    await _db.transaction((txn) async {
      await txn.delete('menu_cache');
      for (final m in menus) {
        await txn.insert('menu_cache', {
          'id': m.id,
          'json': jsonEncode(m.toJson()),
        });
      }
    });
    await setMeta('menu_synced_at', DateTime.now().toUtc().toIso8601String());
  }

  Future<List<Menu>> readMenu() async {
    final rows = await _db.query('menu_cache', orderBy: 'rowid');
    return rows
        .map(
          (r) => Menu.fromJson(
            jsonDecode(r['json'] as String) as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<DateTime?> menuSyncedAt() async {
    final v = await getMeta('menu_synced_at');
    return v == null ? null : DateTime.parse(v).toLocal();
  }

  // ---- pesanan (sync_state: 0 menunggu, 1 terkirim, 2 ditolak) ----

  Future<void> saveOrder(String userId, Order order) async {
    await _db.insert('orders', {
      'id': order.id,
      'user_id': userId,
      'json': jsonEncode(order.toJson()),
      'sync_state': order.syncState.index,
      'sync_error': order.syncError,
      'created_at': order.createdAt.toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Order>> ordersFor(String userId) async {
    final rows = await _db.query(
      'orders',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return rows.map((r) {
      final order = Order.fromJson(
        jsonDecode(r['json'] as String) as Map<String, dynamic>,
      );
      return order.copyWith(
        syncState: SyncState.values[r['sync_state'] as int],
        syncError: r['sync_error'] as String?,
      );
    }).toList();
  }

  // ---- meta ----

  Future<void> setMeta(String key, String value) async {
    await _db.insert('meta', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getMeta(String key) async {
    final rows = await _db.query('meta', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }
}
