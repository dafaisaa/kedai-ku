import 'package:flutter/material.dart';

import 'app_services.dart';
import 'config/app_config.dart';
import 'features/auth/auth_store.dart';
import 'features/auth/login_screen.dart';
import 'features/menu/menu_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppConfig.isConfigured) {
    runApp(const _ConfigMissingApp());
    return;
  }

  final services = await AppServices.create();
  runApp(KedaiKuApp(services: services));
}

class KedaiKuApp extends StatefulWidget {
  final AppServices services;

  const KedaiKuApp({super.key, required this.services});

  @override
  State<KedaiKuApp> createState() => _KedaiKuAppState();
}

class _KedaiKuAppState extends State<KedaiKuApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.services.auth.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    widget.services.auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  /// Saat pengguna keluar (atau sesinya berakhir) di layar mana pun,
  /// kembali ke dasar tumpukan layar, tempat AuthGate menampilkan layar masuk.
  void _onAuthChanged() {
    if (widget.services.auth.status == AuthStatus.signedOut) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kedai-Ku',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.brown, useMaterial3: true),
      home: _AuthGate(services: widget.services),
    );
  }
}

class _AuthGate extends StatelessWidget {
  final AppServices services;

  const _AuthGate({required this.services});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: services.auth,
      builder: (context, _) {
        switch (services.auth.status) {
          case AuthStatus.unknown:
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          case AuthStatus.signedOut:
            return LoginScreen(services: services);
          case AuthStatus.signedIn:
            return MenuListScreen(services: services);
        }
      },
    );
  }
}

class _ConfigMissingApp extends StatelessWidget {
  const _ConfigMissingApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Konfigurasi server belum ada.\n\n'
              'Jalankan dengan:\n'
              'flutter run --dart-define-from-file=env.json',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
