import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../core/error_banner.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import 'order.dart';

class OrderStatusScreen extends StatelessWidget {
  final AppServices services;
  final String orderId;

  const OrderStatusScreen({
    super.key,
    required this.services,
    required this.orderId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Status pesanan'),
        actions: [
          IconButton(
            onPressed: services.orders.sync,
            icon: const Icon(Icons.refresh),
            tooltip: 'Perbarui',
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: services.orders,
        builder: (context, _) {
          final order = services.orders.orderById(orderId);
          if (order == null) {
            return const Center(child: Text('Pesanan tidak ditemukan'));
          }
          final pickup = TimeOfDay.fromDateTime(order.pickupTime)
              .format(context);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (order.syncState == SyncState.pending)
                    Card(
                      color: theme.colorScheme.secondaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.schedule_send,
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Tersimpan di perangkat, belum terkirim ke kedai. '
                                'Akan dikirim otomatis saat jaringan kembali.',
                                style: TextStyle(
                                  color: theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (order.syncState == SyncState.rejected)
                    ErrorBanner(
                      error: RejectedException(
                        order.syncError ?? 'Pesanan ditolak server.',
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          order.syncState == SyncState.synced
                              ? 'Pesanan diterima'
                              : 'Pesanan Anda',
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Chip(label: Text(order.status.label)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Atas nama ${order.customerName}'),
                  Text('Diambil pukul $pickup'),
                  const SizedBox(height: 24),
                  Text('Isi pesanan', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final line in order.lines)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              '${line.quantity}x ${line.menuName}'
                              '${line.variantName != null ? ' (${line.variantName})' : ''}'
                              '${line.note.isNotEmpty ? '\n${line.note}' : ''}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(formatRupiah(line.subtotal)),
                        ],
                      ),
                    ),
                  const Divider(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Total',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        formatRupiah(order.total),
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () =>
                        Navigator.popUntil(context, (route) => route.isFirst),
                    child: const Text('Kembali ke menu'),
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
