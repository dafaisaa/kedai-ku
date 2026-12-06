import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/api_client.dart';
import '../core/errors.dart';
import '../core/local_db.dart';
import '../features/auth/auth_store.dart';
import '../features/cart/cart_line.dart';
import '../features/orders/order.dart';

class OrderRepository extends ChangeNotifier {
  OrderRepository({required this.api, required this.db, required this.auth}) {
    auth.addListener(_onAuthChanged);
  }

  final ApiClient api;
  final LocalDb db;
  final AuthStore auth;

  static const _uuid = Uuid();
  static const _syncInterval = Duration(seconds: 20);

  List<Order> _orders = [];
  String? _activeUser;
  Timer? _timer;
  bool _syncing = false;

  List<Order> get orders => List.unmodifiable(_orders);

  int get pendingCount =>
      _orders.where((o) => o.syncState == SyncState.pending).length;

  Order? orderById(String id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  void _onAuthChanged() {
    final uid = auth.status == AuthStatus.signedIn ? auth.userId : null;
    if (uid == _activeUser) return;
    _activeUser = uid;
    _timer?.cancel();
    _timer = null;

    if (uid == null) {
      _orders = [];
      notifyListeners();
      return;
    }
    _loadLocal(uid).then((_) => sync());
    _timer = Timer.periodic(_syncInterval, (_) => sync());
  }

  Future<void> _loadLocal(String uid) async {
    final list = await db.ordersFor(uid);
    if (_activeUser != uid) return;
    _orders = list;
    notifyListeners();
  }

  /// Simpan ke perangkat dan langsung kembalikan. Pengiriman berjalan sendiri.
  Future<Order> place({
    required String customerName,
    required DateTime pickupTime,
    required List<CartLine> lines,
  }) async {
    final uid = _activeUser;
    if (uid == null) throw StateError('Pengguna belum masuk');

    final order = Order(
      id: _uuid.v4(),
      customerName: customerName,
      pickupTime: pickupTime,
      createdAt: DateTime.now(),
      lines: lines
          .map(
            (l) => OrderLine(
              id: _uuid.v4(),
              menuId: l.menu.id,
              variantId: l.variant?.id,
              menuName: l.menu.name,
              variantName: l.variant?.name,
              quantity: l.quantity,
              note: l.note,
              unitPrice: l.unitPrice,
            ),
          )
          .toList(),
    );
    await db.saveOrder(uid, order);
    await _loadLocal(uid);
    unawaited(sync());
    return order;
  }

  /// Kirim pesanan tertunda (tertua dulu), lalu ambil status terbaru dari server.
  Future<void> sync() async {
    final uid = _activeUser;
    if (uid == null || _syncing) return;
    _syncing = true;
    try {
      final pending = _orders
          .where((o) => o.syncState == SyncState.pending)
          .toList()
          .reversed
          .toList();

      for (final o in pending) {
        try {
          await _push(o);
          await db.saveOrder(
            uid,
            o.copyWith(syncState: SyncState.synced, clearSyncError: true),
          );
        } on RejectedException catch (e) {
          // Ditolak server: jangan dicoba terus-menerus, tampilkan alasannya.
          await db.saveOrder(
            uid,
            o.copyWith(syncState: SyncState.rejected, syncError: e.message),
          );
        }
      }
      await _pull(uid);
    } on AppException {
      // Tanpa jaringan, server bermasalah, atau sesi berakhir:
      // antrean dibiarkan utuh dan dicoba lagi pada putaran berikutnya.
    } finally {
      _syncing = false;
      if (_activeUser == uid) await _loadLocal(uid);
    }
  }

  Future<void> _push(Order o) async {
    const headers = {'Prefer': 'resolution=ignore-duplicates,return=minimal'};
    await api.send(
      'POST',
      '/rest/v1/orders',
      query: {'on_conflict': 'id'},
      headers: headers,
      body: o.orderRow(),
    );
    await api.send(
      'POST',
      '/rest/v1/order_items',
      query: {'on_conflict': 'id'},
      headers: headers,
      body: o.itemRows(),
    );
  }

  Future<void> _pull(String uid) async {
    final data = await api.get(
      '/rest/v1/orders',
      query: {
        'select': '*,order_items(*)',
        'user_id': 'eq.$uid',
        'order': 'created_at.desc',
      },
    );
    for (final row in data as List) {
      final order = Order.fromJson(row as Map<String, dynamic>)
          .copyWith(syncState: SyncState.synced);
      await db.saveOrder(uid, order);
    }
  }

  // ---- khusus pemilik ----

  Future<List<Order>> fetchAll() async {
    final data = await api.get(
      '/rest/v1/orders',
      query: {'select': '*,order_items(*)', 'order': 'created_at.desc'},
    );
    return (data as List)
        .map(
          (j) =>
              Order.fromJson(j as Map<String, dynamic>)
                  .copyWith(syncState: SyncState.synced),
        )
        .toList();
  }

  Future<void> updateStatus(String orderId, OrderStatus status) async {
    final res = await api.send(
      'PATCH',
      '/rest/v1/orders',
      query: {'id': 'eq.$orderId'},
      headers: {'Prefer': 'return=representation'},
      body: {'status': status.name},
    );
    if (res is List && res.isEmpty) {
      throw const RejectedException(
        'Status tidak berubah. Anda mungkin tidak berhak mengubahnya.',
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
