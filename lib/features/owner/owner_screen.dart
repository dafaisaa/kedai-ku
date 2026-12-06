import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../core/error_banner.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../menu/menu.dart';
import '../orders/order.dart';

class OwnerScreen extends StatelessWidget {
  final AppServices services;

  const OwnerScreen({super.key, required this.services});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kelola kedai'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pesanan'),
              Tab(text: 'Menu'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OwnerOrdersTab(services: services),
            _OwnerMenuTab(services: services),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- pesanan

class _OwnerOrdersTab extends StatefulWidget {
  final AppServices services;

  const _OwnerOrdersTab({required this.services});

  @override
  State<_OwnerOrdersTab> createState() => _OwnerOrdersTabState();
}

class _OwnerOrdersTabState extends State<_OwnerOrdersTab> {
  List<Order>? _orders;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.services.orders.fetchAll();
      if (mounted) setState(() => _orders = list);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setStatus(Order order, OrderStatus status) async {
    try {
      await widget.services.orders.updateStatus(order.id, status);
      await _load();
    } on AppException catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = _orders ?? const <Order>[];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (_error != null) ErrorBanner(error: _error!, onRetry: _load),
              if (_loading && _orders == null)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (!_loading && _orders != null && orders.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('Belum ada pesanan masuk')),
                ),
              for (final o in orders)
                _OwnerOrderCard(order: o, onSetStatus: (s) => _setStatus(o, s)),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerOrderCard extends StatelessWidget {
  final Order order;
  final ValueChanged<OrderStatus> onSetStatus;

  const _OwnerOrderCard({required this.order, required this.onSetStatus});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = order.status.next;
    final pickup = TimeOfDay.fromDateTime(order.pickupTime).format(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.customerName,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Chip(label: Text(order.status.label)),
              ],
            ),
            Text('Ambil pukul $pickup · ${formatRupiah(order.total)}'),
            const SizedBox(height: 8),
            for (final l in order.lines)
              Text(
                '${l.quantity}x ${l.menuName}'
                '${l.variantName != null ? ' (${l.variantName})' : ''}'
                '${l.note.isNotEmpty ? ' - ${l.note}' : ''}',
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (next != null)
                  FilledButton.tonal(
                    onPressed: () => onSetStatus(next),
                    child: Text('Jadikan "${next.label}"'),
                  ),
                if (order.status.canCancel)
                  TextButton(
                    onPressed: () => onSetStatus(OrderStatus.dibatalkan),
                    child: const Text('Batalkan'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------- menu

class _OwnerMenuTab extends StatelessWidget {
  final AppServices services;

  const _OwnerMenuTab({required this.services});

  Future<void> _toggle(BuildContext context, Menu m, bool value) async {
    try {
      await services.menus.update(
        m.id,
        name: m.name,
        category: m.category,
        price: m.price,
        available: value,
      );
    } on AppException catch (e) {
      if (context.mounted) showErrorSnackBar(context, e);
    }
  }

  Future<void> _delete(BuildContext context, Menu m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus menu?'),
        content: Text('"${m.name}" akan dihapus dari daftar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await services.menus.delete(m.id);
    } on AppException catch (e) {
      if (context.mounted) showErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => showDialog(
          context: context,
          builder: (_) => _MenuFormDialog(services: services),
        ),
        tooltip: 'Tambah menu',
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: services.menus,
        builder: (context, _) {
          final menus = services.menus.menus;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 88),
                children: [
                  if (services.menus.error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ErrorBanner(
                        error: services.menus.error!,
                        onRetry: services.menus.load,
                      ),
                    ),
                  for (final m in menus)
                    ListTile(
                      title: Text(m.name),
                      subtitle: Text(
                        '${m.category} · ${formatRupiah(m.price)}',
                      ),
                      onTap: () => showDialog(
                        context: context,
                        builder: (_) =>
                            _MenuFormDialog(services: services, existing: m),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: m.available,
                            onChanged: (v) => _toggle(context, m, v),
                          ),
                          IconButton(
                            onPressed: () => _delete(context, m),
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Hapus',
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MenuFormDialog extends StatefulWidget {
  final AppServices services;
  final Menu? existing;

  const _MenuFormDialog({required this.services, this.existing});

  @override
  State<_MenuFormDialog> createState() => _MenuFormDialogState();
}

class _MenuFormDialogState extends State<_MenuFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _price;
  late bool _available;
  bool _saving = false;
  Object? _error;
  String? _localError;

  @override
  void initState() {
    super.initState();
    final m = widget.existing;
    _name = TextEditingController(text: m?.name ?? '');
    _category = TextEditingController(text: m?.category ?? '');
    _price = TextEditingController(text: m == null ? '' : '${m.price}');
    _available = m?.available ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final category = _category.text.trim();
    final price = int.tryParse(_price.text.trim());
    if (name.isEmpty || category.isEmpty || price == null || price < 0) {
      setState(
        () => _localError = 'Nama, kategori, dan harga (angka) wajib diisi',
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
      _localError = null;
    });
    try {
      final repo = widget.services.menus;
      final existing = widget.existing;
      if (existing == null) {
        await repo.create(
          name: name,
          category: category,
          price: price,
          available: _available,
        );
      } else {
        await repo.update(
          existing.id,
          name: name,
          category: category,
          price: price,
          available: _available,
        );
      }
      if (mounted) Navigator.pop(context);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Tambah menu' : 'Ubah menu'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null) ErrorBanner(error: _error!),
            if (_localError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _localError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nama'),
            ),
            TextField(
              controller: _category,
              decoration: const InputDecoration(labelText: 'Kategori'),
            ),
            TextField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Harga (Rp)'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tersedia'),
              value: _available,
              onChanged: (v) => setState(() => _available = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
