import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../core/error_banner.dart';
import '../../core/format.dart';
import '../account/account_screen.dart';
import '../cart/cart_screen.dart';
import '../orders/orders_screen.dart';
import '../owner/owner_screen.dart';
import 'menu.dart';
import 'menu_detail_screen.dart';

class MenuListScreen extends StatefulWidget {
  final AppServices services;

  const MenuListScreen({super.key, required this.services});

  @override
  State<MenuListScreen> createState() => _MenuListScreenState();
}

class _MenuListScreenState extends State<MenuListScreen> {
  AppServices get s => widget.services;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => s.menus.load());
  }

  void _push(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kedai-Ku'),
        actions: [
          if (s.auth.isOwner)
            IconButton(
              onPressed: () => _push(OwnerScreen(services: s)),
              icon: const Icon(Icons.storefront_outlined),
              tooltip: 'Kelola kedai',
            ),
          ListenableBuilder(
            listenable: s.orders,
            builder: (context, _) => IconButton(
              onPressed: () => _push(OrdersScreen(services: s)),
              tooltip: 'Pesanan saya',
              icon: Badge(
                isLabelVisible: s.orders.pendingCount > 0,
                label: Text('${s.orders.pendingCount}'),
                child: const Icon(Icons.receipt_long_outlined),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: s.cart,
            builder: (context, _) => IconButton(
              onPressed: () => _push(CartScreen(services: s)),
              tooltip: 'Keranjang',
              icon: Badge(
                isLabelVisible: s.cart.itemCount > 0,
                label: Text('${s.cart.itemCount}'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
            ),
          ),
          IconButton(
            onPressed: () => _push(AccountScreen(services: s)),
            icon: const Icon(Icons.person_outline),
            tooltip: 'Akun',
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: s.menus,
        builder: (context, _) {
          final menus = s.menus;
          final children = <Widget>[];

          if (menus.error != null) {
            children.add(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ErrorBanner(error: menus.error!, onRetry: menus.load),
              ),
            );
          }
          if (menus.fromCache && menus.lastSync != null) {
            children.add(
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Text(
                  'Menampilkan data terakhir (${formatDateTime(menus.lastSync!)})',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            );
          }

          if (menus.menus.isEmpty) {
            children.add(
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: menus.loading
                      ? const CircularProgressIndicator()
                      : const Text('Belum ada menu'),
                ),
              ),
            );
          }

          for (final category in menus.categories()) {
            children.add(_CategoryHeader(title: category));
            for (final menu in menus.byCategory(category)) {
              children.add(_MenuTile(menu: menu, services: s));
            }
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: RefreshIndicator(
                onRefresh: menus.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: children,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  final String title;

  const _CategoryHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final Menu menu;
  final AppServices services;

  const _MenuTile({required this.menu, required this.services});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: menu.available,
      title: Text(menu.name),
      subtitle: menu.variants.isEmpty
          ? null
          : Text('${menu.variants.length} pilihan varian'),
      trailing: Text(menu.available ? formatRupiah(menu.price) : 'Habis'),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                MenuDetailScreen(menu: menu, cartStore: services.cart),
          ),
        );
      },
    );
  }
}
