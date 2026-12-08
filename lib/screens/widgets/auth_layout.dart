import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import 'auth_widgets.dart';

/// Kerangka bersama layar Masuk dan Daftar: header lengkung + isi form.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.animation,
    required this.subtitle,
    required this.child,
    this.fromFullScreen = false,
    this.onBack,
  });

  final Animation<double> animation;
  final String subtitle;
  final Widget child;

  /// true = header menyusut dari layar penuh (lanjutan dari splash).
  final bool fromFullScreen;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).height;
    final header = authHeaderHeight(context);
    // Form selalu memakai tema terang agar kontras dengan latarnya.
    return Theme(
      data: AppTheme.light(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedBuilder(
                  animation: animation,
                  builder: (_, __) {
                    final t = fromFullScreen
                        ? const Interval(0, 0.45, curve: Curves.easeInOutCubic)
                            .transform(animation.value)
                        : 1.0;
                    return WaveBackdrop(
                      height: lerpDouble(screen, header, t)!,
                      curve: t,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: _title(context),
                      ),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 28),
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(28, onBack == null ? 28 : 8, 28, 0),
        child: Reveal(
          animation: animation,
          start: 0.3,
          end: 0.55,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (onBack != null)
                IconButton(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                  tooltip: 'Kembali',
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: onBack,
                ),
              Text(AppConstants.appName.toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      letterSpacing: 5,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(subtitle,
                  style: const TextStyle(color: Color(0xFFC3D2F5), fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}
