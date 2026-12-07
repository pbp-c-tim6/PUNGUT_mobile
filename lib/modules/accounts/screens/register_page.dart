import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';

/// Modul 1 - Registrasi akun.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _displayName = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();
  bool _loading = false;
  bool _hidePassword = true;
  bool _hidePasswordConfirmation = true;
  String? _error;

  @override
  void dispose() {
    _displayName.dispose();
    _username.dispose();
    _password.dispose();
    _passwordConfirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await context.read<Session>().register(
        username: _username.text.trim(),
        password: _password.text,
        passwordConfirmation: _passwordConfirmation.text,
        displayName: _displayName.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onVisibilityChanged,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: obscure ? 'Tampilkan password' : 'Sembunyikan password',
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: onVisibilityChanged,
        ),
      ),
      textInputAction: label == 'Ulangi password'
          ? TextInputAction.done
          : TextInputAction.next,
      autofillHints: const [AutofillHints.newPassword],
      onFieldSubmitted: label == 'Ulangi password' ? (_) => _submit() : null,
      validator: (value) {
        if (value == null || value.isEmpty) return '$label wajib diisi';
        if (value.length < 8) return 'Password minimal 8 karakter';
        if (label == 'Ulangi password' && value != _password.text) {
          return 'Password tidak sama';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 48,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.eco_outlined,
                      size: 56,
                      color: PungutColors.green,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Bergabung dengan PUNGUT',
                      style: textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Buat akun untuk ikut event dan catat aksi bersih-bersihmu.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _displayName,
                            decoration: const InputDecoration(
                              labelText: 'Nama tampil',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Nama tampil wajib diisi'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _username,
                            decoration: const InputDecoration(
                              labelText: 'Username',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.username],
                            validator: (value) {
                              final username = value?.trim() ?? '';
                              if (username.isEmpty) {
                                return 'Username wajib diisi';
                              }
                              if (username.length < 3) {
                                return 'Username minimal 3 karakter';
                              }
                              if (!RegExp(r'^[A-Za-z0-9_.]+$')
                                  .hasMatch(username)) {
                                return 'Gunakan huruf, angka, titik, atau garis bawah';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          _passwordField(
                            controller: _password,
                            label: 'Password',
                            obscure: _hidePassword,
                            onVisibilityChanged: () =>
                                setState(() => _hidePassword = !_hidePassword),
                          ),
                          const SizedBox(height: 12),
                          _passwordField(
                            controller: _passwordConfirmation,
                            label: 'Ulangi password',
                            obscure: _hidePasswordConfirmation,
                            onVisibilityChanged: () => setState(
                              () => _hidePasswordConfirmation =
                                  !_hidePasswordConfirmation,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Daftar'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Sudah punya akun? Masuk'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
