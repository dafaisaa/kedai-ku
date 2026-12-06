import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../core/error_banner.dart';
import '../../core/errors.dart';

class LoginScreen extends StatefulWidget {
  final AppServices services;

  const LoginScreen({super.key, required this.services});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _registerMode = false;
  bool _loading = false;
  Object? _error;
  String? _localError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;

    if (!email.contains('@') || email.length < 5) {
      setState(() {
        _error = null;
        _localError = 'Masukkan email yang valid';
      });
      return;
    }
    if (password.length < 6) {
      setState(() {
        _error = null;
        _localError = 'Kata sandi minimal 6 karakter';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _localError = null;
    });
    try {
      final auth = widget.services.auth;
      if (_registerMode) {
        await auth.signUp(email, password);
      } else {
        await auth.signIn(email, password);
      }
      // Berhasil: AuthGate otomatis berpindah ke layar menu.
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = widget.services.auth;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                Text('Kedai-Ku', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(_registerMode ? 'Buat akun baru' : 'Masuk untuk memesan'),
                const SizedBox(height: 16),
                if (auth.sessionExpired)
                  const ErrorBanner(error: SessionExpiredException()),
                if (_error != null) ErrorBanner(error: _error!),
                if (_localError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _localError!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata sandi',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _loading ? null : _submit(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_registerMode ? 'Daftar' : 'Masuk'),
                ),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                          _registerMode = !_registerMode;
                          _error = null;
                          _localError = null;
                        }),
                  child: Text(
                    _registerMode
                        ? 'Sudah punya akun? Masuk'
                        : 'Belum punya akun? Daftar',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
