import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Tinggi header lengkung pada layar Masuk dan Daftar.
double authHeaderHeight(BuildContext context) =>
    math.max(220.0, MediaQuery.sizeOf(context).height * 0.31);

/// Bidang gradasi dengan tepi bawah melengkung.
/// [curve] 0 = rata (layar penuh), 1 = lengkung penuh.
class WaveBackdrop extends StatelessWidget {
  const WaveBackdrop({super.key, required this.height, required this.curve, this.child});

  final double height;
  final double curve;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _WaveClipper(curve),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppTheme.gradient),
        child: child,
      ),
    );
  }
}

class _WaveClipper extends CustomClipper<Path> {
  _WaveClipper(this.curve);
  final double curve;

  @override
  Path getClip(Size s) {
    final left = s.height * lerpDouble(1, 0.83, curve)!;
    final right = s.height * lerpDouble(1, 0.34, curve)!;
    final control = s.height * lerpDouble(1, 1.33, curve)!;
    return Path()
      ..lineTo(0, left)
      ..quadraticBezierTo(s.width * 0.45, control, s.width, right)
      ..lineTo(s.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(_WaveClipper old) => old.curve != curve;
}

/// Muncul pelan sambil naik, pada rentang [start]..[end] dari animasi induk.
class Reveal extends StatelessWidget {
  const Reveal({
    super.key,
    required this.animation,
    required this.start,
    required this.end,
    required this.child,
  });

  final Animation<double> animation;
  final double start;
  final double end;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (_, child) {
        final t = Interval(start, end, curve: Curves.easeOutCubic)
            .transform(animation.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, 24 * (1 - t)), child: child),
        );
      },
    );
  }
}

/// Label di atas kolom isian.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 14),
        child: Text(text,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );
}

/// Tombol gradasi yang mengecil menjadi kapsul berisi titik cair saat loading.
class LiquidButton extends StatelessWidget {
  const LiquidButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, box) => Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOutCubic,
          width: loading ? 120 : box.maxWidth,
          height: 54,
          decoration: BoxDecoration(
            gradient: AppTheme.gradient,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: loading ? null : onPressed,
              child: Center(
                child: loading
                    ? const _LiquidDots()
                    : Text(label,
                        maxLines: 1,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidDots extends StatefulWidget {
  const _LiquidDots();

  @override
  State<_LiquidDots> createState() => _LiquidDotsState();
}

class _LiquidDotsState extends State<_LiquidDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(64, 24), painter: _LiquidPainter(_c));
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.9);
    final center = size.center(Offset.zero);
    final dx = math.sin(t.value * 2 * math.pi) * 22;
    final small = center.translate(dx, 0);
    const big = 8.0, little = 4.5;

    // "Leher" cairan yang menipis ketika kedua titik menjauh.
    final stretch = dx.abs() / 20;
    if (stretch < 1 && dx.abs() > 1) {
      final neck = little * (1 - stretch);
      final mid = center.dx + dx / 2;
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy - big * 0.8)
          ..quadraticBezierTo(mid, center.dy - neck, small.dx, small.dy - little)
          ..lineTo(small.dx, small.dy + little)
          ..quadraticBezierTo(mid, center.dy + neck, center.dx, center.dy + big * 0.8)
          ..close(),
        paint,
      );
    }
    canvas.drawCircle(center, big, paint);
    canvas.drawCircle(small, little, paint);
  }

  @override
  bool shouldRepaint(_LiquidPainter old) => false;
}

/// Lengkungan turun menutup layar, halaman berganti di baliknya, lalu memudar.
/// Future selesai ketika layar sudah tertutup penuh.
Future<void> playCurtain(BuildContext context) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final from = authHeaderHeight(context);
  final covered = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Curtain(
      from: from,
      onCovered: covered.complete,
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
  return covered.future;
}

class _Curtain extends StatefulWidget {
  const _Curtain({required this.from, required this.onCovered, required this.onDone});
  final double from;
  final VoidCallback onCovered;
  final VoidCallback onDone;

  @override
  State<_Curtain> createState() => _CurtainState();
}

class _CurtainState extends State<_Curtain> with TickerProviderStateMixin {
  late final AnimationController _cover =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  late final AnimationController _fade =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 450));

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    await _cover.forward();
    widget.onCovered();
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    await _fade.forward();
    widget.onDone();
  }

  @override
  void dispose() {
    _cover.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).height;
    return AbsorbPointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([_cover, _fade]),
        builder: (_, __) {
          final t = Curves.easeInOutCubic.transform(_cover.value);
          return Opacity(
            opacity: 1 - _fade.value,
            child: Align(
              alignment: Alignment.topCenter,
              child: WaveBackdrop(
                height: lerpDouble(widget.from, screen, t)!,
                curve: 1 - t * t,
              ),
            ),
          );
        },
      ),
    );
  }
}
