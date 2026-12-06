enum OrderStatus {
  baru('Baru'),
  diproses('Diproses'),
  siap('Siap diambil'),
  selesai('Selesai'),
  dibatalkan('Dibatalkan');

  final String label;
  const OrderStatus(this.label);

  OrderStatus? get next {
    switch (this) {
      case OrderStatus.baru:
        return OrderStatus.diproses;
      case OrderStatus.diproses:
        return OrderStatus.siap;
      case OrderStatus.siap:
        return OrderStatus.selesai;
      case OrderStatus.selesai:
      case OrderStatus.dibatalkan:
        return null;
    }
  }

  bool get canCancel =>
      this == OrderStatus.baru || this == OrderStatus.diproses;

  static OrderStatus fromName(String name) => OrderStatus.values.firstWhere(
    (s) => s.name == name,
    orElse: () => OrderStatus.baru,
  );
}

/// Posisi pesanan terhadap server.
enum SyncState { pending, synced, rejected }

/// Satu baris pesanan. Nama dan harga disalin saat memesan, sehingga riwayat
/// tidak berubah ketika menu diganti kemudian.
class OrderLine {
  final String id;
  final String? menuId;
  final String? variantId;
  final String menuName;
  final String? variantName;
  final int quantity;
  final String note;
  final int unitPrice;

  const OrderLine({
    required this.id,
    required this.menuId,
    required this.variantId,
    required this.menuName,
    required this.variantName,
    required this.quantity,
    required this.note,
    required this.unitPrice,
  });

  int get subtotal => unitPrice * quantity;

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
    id: j['id'] as String,
    menuId: j['menu_id'] as String?,
    variantId: j['variant_id'] as String?,
    menuName: j['menu_name'] as String,
    variantName: j['variant_name'] as String?,
    quantity: (j['quantity'] as num).toInt(),
    note: (j['note'] as String?) ?? '',
    unitPrice: (j['unit_price'] as num).toInt(),
  );

  Map<String, dynamic> toJson({required String orderId}) => {
    'id': id,
    'order_id': orderId,
    'menu_id': menuId,
    'variant_id': variantId,
    'menu_name': menuName,
    'variant_name': variantName,
    'quantity': quantity,
    'note': note,
    'unit_price': unitPrice,
  };
}

class Order {
  /// UUID dibuat di perangkat. Server memakainya sebagai kunci, jadi mengirim
  /// pesanan yang sama dua kali tidak menghasilkan dua pesanan.
  final String id;
  final String customerName;
  final DateTime pickupTime;
  final List<OrderLine> lines;
  final OrderStatus status;
  final DateTime createdAt;
  final SyncState syncState;
  final String? syncError;

  const Order({
    required this.id,
    required this.customerName,
    required this.pickupTime,
    required this.lines,
    this.status = OrderStatus.baru,
    required this.createdAt,
    this.syncState = SyncState.pending,
    this.syncError,
  });

  int get total => lines.fold(0, (sum, l) => sum + l.subtotal);

  Order copyWith({
    OrderStatus? status,
    SyncState? syncState,
    String? syncError,
    bool clearSyncError = false,
  }) {
    return Order(
      id: id,
      customerName: customerName,
      pickupTime: pickupTime,
      lines: lines,
      status: status ?? this.status,
      createdAt: createdAt,
      syncState: syncState ?? this.syncState,
      syncError: clearSyncError ? null : (syncError ?? this.syncError),
    );
  }

  factory Order.fromJson(Map<String, dynamic> j) {
    final items = (j['order_items'] as List?) ?? const [];
    return Order(
      id: j['id'] as String,
      customerName: j['customer_name'] as String,
      pickupTime: DateTime.parse(j['pickup_time'] as String).toLocal(),
      status: OrderStatus.fromName(j['status'] as String),
      createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
      lines: items
          .map((i) => OrderLine.fromJson(i as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Baris untuk tabel orders di server.
  Map<String, dynamic> orderRow() => {
    'id': id,
    'customer_name': customerName,
    'pickup_time': pickupTime.toUtc().toIso8601String(),
    'status': status.name,
    'total': total,
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  /// Baris untuk tabel order_items di server.
  List<Map<String, dynamic>> itemRows() =>
      lines.map((l) => l.toJson(orderId: id)).toList();

  Map<String, dynamic> toJson() => {...orderRow(), 'order_items': itemRows()};
}
