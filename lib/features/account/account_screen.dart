import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app_services.dart';

class AccountScreen extends StatelessWidget {
  final AppServices services;

  const AccountScreen({super.key, required this.services});

  @override
  Widget build(BuildContext context) {
    final auth = services.auth;

    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: Text(auth.email ?? '-'),
                subtitle: Text(auth.isOwner ? 'Pemilik kedai' : 'Pembeli'),
              ),
              ListenableBuilder(
                listenable: services.orders,
                builder: (context, _) {
                  final n = services.orders.pendingCount;
                  return ListTile(
                    leading: const Icon(Icons.sync),
                    title: Text(
                      n == 0
                          ? 'Semua pesanan sudah terkirim'
                          : '$n pesanan menunggu dikirim',
                    ),
                    trailing: n == 0
                        ? null
                        : TextButton(
                            onPressed: services.orders.sync,
                            child: const Text('Kirim sekarang'),
                          ),
                  );
                },
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: () => auth.signOut(),
                child: const Text('Keluar'),
              ),
              if (kDebugMode) ...[
                const Divider(height: 40),
                Text(
                  'Hanya untuk pengujian (mode debug)',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    await services.tokens.corruptForTesting();
                    await services.menus.load();
                  },
                  child: const Text('Rusak token (simulasi sesi berakhir)'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
