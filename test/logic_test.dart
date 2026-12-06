import 'package:flutter_test/flutter_test.dart';
import 'package:kedai_ku/core/error_banner.dart';
import 'package:kedai_ku/core/errors.dart';
import 'package:kedai_ku/core/format.dart';
import 'package:kedai_ku/features/cart/cart_line.dart';
import 'package:kedai_ku/features/cart/cart_store.dart';
import 'package:kedai_ku/features/menu/menu.dart';
import 'package:kedai_ku/features/orders/order.dart';

void main() {
  const kopi = Menu(
    id: 'm1',
    category: 'Kopi',
    name: 'Kopi Susu',
    price: 18000,
    variants: [Variant(id: 'v1', name: 'Large', extraPrice: 4000)],
  );

  test('formatRupiah memakai titik pemisah ribuan', () {
    expect(formatRupiah(18000), 'Rp 18.000');
    expect(formatRupiah(1250000), 'Rp 1.250.000');
  });

  test('Menu bisa disimpan ke JSON lalu dibaca kembali', () {
    final back = Menu.fromJson(kopi.toJson());
    expect(back.price, 18000);
    expect(back.variants.single.extraPrice, 4000);
  });

  test('CartStore menggabungkan baris yang sama', () {
    final cart = CartStore();
    cart.add(const CartLine(menu: kopi, quantity: 1));
    cart.add(const CartLine(menu: kopi, quantity: 2));
    expect(cart.lines.length, 1);
    expect(cart.total, 54000);
  });

  test('Status pesanan hanya maju satu langkah', () {
    expect(OrderStatus.baru.next, OrderStatus.diproses);
    expect(OrderStatus.selesai.next, isNull);
    expect(OrderStatus.siap.canCancel, isFalse);
  });

  test('Tiga jenis kegagalan dijelaskan berbeda', () {
    final a = describeError(const NoConnectionException());
    final b = describeError(const SessionExpiredException());
    final c = describeError(const RejectedException('Harga tidak valid'));
    expect(a.title, isNot(b.title));
    expect(b.title, isNot(c.title));
  });
}
