import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;

  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1700))
    ..forward();

  @override
  void dispose() {
    _intro.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final started = DateTime.now();
    // Jika berhasil, redirect GoRouter otomatis membawa ke /home.
    await context.read<AuthProvider>().login(
      _email.text,
      _password.text,
      beforeEnter: () async {
        // Beri waktu animasi loading terlihat, lalu tutup layar.
        final wait = const Duration(milliseconds: 1400) -
            DateTime.now().difference(started);
        if (!wait.isNegative) await Future.delayed(wait);
        if (mounted) await playCurtain(context);
      },
    );
  }

  void _info(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Widget _step(int i, Widget child) => Reveal(
        animation: _intro,
        start: 0.4 + i * 0.07,
        end: 0.65 + i * 0.07,
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AuthLayout(
      animation: _intro,
      fromFullScreen: true,
      subtitle: 'Selamat datang! Masuk untuk melanjutkan',
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _step(
              0,
              const Text('Masuk',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
            ),
            _step(
              1,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FieldLabel('Email'),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(hintText: 'Masukkan email'),
                    validator: Validators.email,
                  ),
                ],
              ),
            ),
            _step(
              2,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FieldLabel('Kata Sandi'),
                  TextFormField(
                    controller: _password,
                    obscureText: _hide,
                    decoration: InputDecoration(
                      hintText: 'Masukkan kata sandi',
                      suffixIcon: IconButton(
                        icon: Icon(_hide
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: () => setState(() => _hide = !_hide),
                      ),
                    ),
                    validator: Validators.password,
                  ),
                ],
              ),
            ),
            _step(
              3,
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _info(
                      'Fitur reset sandi memerlukan server (pengembangan lanjutan)'),
                  child: const Text('Lupa sandi?'),
                ),
              ),
            ),
            if (auth.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(auth.error!, style: const TextStyle(color: Colors.red)),
              ),
            _step(
              4,
              LiquidButton(label: 'Masuk', loading: auth.loading, onPressed: _submit),
            ),
            _step(
              5,
              Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 22),
                    child: Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14),
                          child: Text('Atau'),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                  ),
                  Material(
                    color: Colors.white,
                    elevation: 3,
                    shadowColor: Colors.black26,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Lanjut dengan Google',
                      iconSize: 36,
                      icon: const Icon(Icons.g_mobiledata),
                      onPressed: () => _info(
                          'Login Google memerlukan konfigurasi Firebase (pengembangan lanjutan)'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _step(
              5,
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Belum punya akun?'),
                  TextButton(
                    onPressed: auth.loading
                        ? null
                        : () {
                            context.read<AuthProvider>().clearError();
                            context.go('/register');
                          },
                    child: const Text('Daftar',
                        style: TextStyle(fontWeight: FontWeight.w700)),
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
