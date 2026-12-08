import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..forward();

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _intro.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await context
        .read<AuthProvider>()
        .register(_name.text, _email.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AuthLayout(
      animation: _intro,
      subtitle: 'Buat akun baru untuk mulai',
      onBack: () {
        context.read<AuthProvider>().clearError();
        context.go('/login');
      },
      child: Reveal(
        animation: _intro,
        start: 0.2,
        end: 1,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Daftar',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
              const FieldLabel('Nama Lengkap'),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Masukkan nama'),
                validator: (v) => Validators.required(v, 'Nama'),
              ),
              const FieldLabel('Email'),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'Masukkan email'),
                validator: Validators.email,
              ),
              const FieldLabel('Kata Sandi'),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(hintText: 'Minimal 6 karakter'),
                validator: Validators.password,
              ),
              const FieldLabel('Ulangi Kata Sandi'),
              TextFormField(
                controller: _confirm,
                obscureText: true,
                decoration: const InputDecoration(hintText: 'Ketik ulang kata sandi'),
                validator: (v) => v != _password.text ? 'Kata sandi tidak sama' : null,
              ),
              const SizedBox(height: 24),
              if (auth.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(auth.error!, style: const TextStyle(color: Colors.red)),
                ),
              LiquidButton(label: 'Daftar', loading: auth.loading, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
