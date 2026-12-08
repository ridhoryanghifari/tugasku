import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

/// Layar pembuka. Perpindahan ke Login/Beranda ditangani redirect GoRouter
/// setelah AuthProvider.init() selesai memeriksa sesi login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2100))
    ..forward();

  // Muncul, tahan, lalu memudar sebelum pindah halaman.
  late final Animation<double> _title = _fade(15, 45);
  late final Animation<double> _tagline = _fade(30, 30);

  Animation<double> _fade(double delay, double hold) => TweenSequence<double>([
        TweenSequenceItem(tween: ConstantTween(0), weight: delay),
        TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 25),
        TweenSequenceItem(tween: ConstantTween(1), weight: hold),
        TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 15),
      ]).animate(_c);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(gradient: AppTheme.gradient),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FadeTransition(
                opacity: _title,
                child: Text(AppConstants.appName.toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        letterSpacing: 8,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 12),
              FadeTransition(
                opacity: _tagline,
                child: const Text('Atur tugas, raih prestasi',
                    style: TextStyle(color: Color(0xFFC3D2F5))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
