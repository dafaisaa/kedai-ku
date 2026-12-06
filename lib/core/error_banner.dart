import 'package:flutter/material.dart';

import 'errors.dart';

class ErrorInfo {
  final IconData icon;
  final String title;
  final String message;
  const ErrorInfo(this.icon, this.title, this.message);
}

ErrorInfo describeError(Object e) {
  if (e is NoConnectionException) {
    return const ErrorInfo(
      Icons.wifi_off,
      'Tidak ada koneksi',
      'Periksa jaringan Anda. Data yang sudah dimuat tetap bisa dibaca.',
    );
  }
  if (e is SessionExpiredException) {
    return const ErrorInfo(
      Icons.lock_clock,
      'Sesi berakhir',
      'Silakan masuk lagi.',
    );
  }
  if (e is RejectedException) {
    return ErrorInfo(Icons.error_outline, 'Ditolak server', e.message);
  }
  if (e is ServerException) {
    return const ErrorInfo(
      Icons.cloud_off,
      'Server bermasalah',
      'Ini bukan kesalahan Anda. Coba lagi beberapa saat lagi.',
    );
  }
  return ErrorInfo(Icons.warning_amber, 'Kesalahan tak terduga', '$e');
}

class ErrorBanner extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;

  const ErrorBanner({super.key, required this.error, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final info = describeError(error);

    final Color bg;
    final Color fg;
    if (error is NoConnectionException) {
      bg = scheme.secondaryContainer;
      fg = scheme.onSecondaryContainer;
    } else if (error is SessionExpiredException) {
      bg = scheme.tertiaryContainer;
      fg = scheme.onTertiaryContainer;
    } else {
      bg = scheme.errorContainer;
      fg = scheme.onErrorContainer;
    }

    return Card(
      color: bg,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(info.icon, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.title,
                    style: TextStyle(color: fg, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(info.message, style: TextStyle(color: fg)),
                  if (onRetry != null)
                    TextButton(
                      onPressed: onRetry,
                      child: const Text('Coba lagi'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showErrorSnackBar(BuildContext context, Object error) {
  final info = describeError(error);
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text('${info.title}: ${info.message}')));
}
