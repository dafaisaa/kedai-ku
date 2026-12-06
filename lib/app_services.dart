import 'core/api_client.dart';
import 'core/local_db.dart';
import 'core/token_storage.dart';
import 'data/menu_repository.dart';
import 'data/order_repository.dart';
import 'features/auth/auth_store.dart';
import 'features/cart/cart_store.dart';

class AppServices {
  AppServices._({
    required this.tokens,
    required this.api,
    required this.auth,
    required this.db,
    required this.menus,
    required this.orders,
    required this.cart,
  });

  final TokenStorage tokens;
  final ApiClient api;
  final AuthStore auth;
  final LocalDb db;
  final MenuRepository menus;
  final OrderRepository orders;
  final CartStore cart;

  static Future<AppServices> create() async {
    final tokens = TokenStorage();
    final api = ApiClient(tokens: tokens);
    final auth = AuthStore(api: api, tokens: tokens);
    final db = await LocalDb.open();
    final menus = MenuRepository(api: api, db: db);
    final orders = OrderRepository(api: api, db: db, auth: auth);
    final cart = CartStore();

    await menus.loadCache(); // menu terakhir langsung siap tanpa jaringan
    await auth.restore(); // sesi dipulihkan dari penyimpanan aman

    return AppServices._(
      tokens: tokens,
      api: api,
      auth: auth,
      db: db,
      menus: menus,
      orders: orders,
      cart: cart,
    );
  }

  void dispose() {
    orders.dispose();
    menus.dispose();
    cart.dispose();
    auth.dispose();
  }
}
