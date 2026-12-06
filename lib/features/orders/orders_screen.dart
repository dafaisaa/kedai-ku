import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../core/format.dart';
import 'order.dart';
import 'order_status_screen.dart';

class OrdersScreen extends StatelessWidget {
  final AppServices services;

  const OrdersScreen({super.key, required this.services});

  String _syncLabel(Order o) {
    switch (o.syncState) {
      case SyncState.pending:
        return 'Menunggu dikirim';
      case SyncState.rejected:
        return 'Ditolak server';
      case SyncState.synced:
        return 'Terkirim';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan saya')),
      body: ListenableBuilder(
        listenable: services.orders,
        builder: (context, _) {
          final orders = services.orders.orders;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: RefreshIndicator(
                onRefresh: services.orders.sync,
                child: orders.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: Text('Belum ada pesanan')),
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: orders.length,
                        itemBuilder: (context, i) {
                          final o = orders[i];
                          return ListTile(
                            title: Text(
                              '${formatDateTime(o.createdAt)} · ${formatRupiah(o.total)}',
                            ),
                            subtitle: Text(
                              '${o.status.label} · ${_syncLabel(o)}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OrderStatusScreen(
                                  services: services,
                                  orderId: o.id,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
