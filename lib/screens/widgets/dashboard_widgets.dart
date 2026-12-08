import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';

/// Header lengkung bergradasi untuk seluruh halaman aplikasi, selaras dengan layar Login.
class WavePageHeader extends StatelessWidget {
  const WavePageHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.onBack,
    this.actions = const [],
    this.height = 114,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final VoidCallback? onBack;
  final List<Widget> actions;

  /// Tinggi area konten header di bawah status bar.
  final double height;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final totalHeight = height + topInset;
    final minRightY = topInset + (subtitle != null ? 78.0 : 68.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ClipPath(
        clipper: _HeaderWaveClipper(minRightY: minRightY),
        child: Container(
          height: totalHeight,
          width: double.infinity,
          decoration: const BoxDecoration(gradient: AppTheme.gradient),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(onBack == null ? 20 : 8, 8, 10, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (onBack != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: IconButton(
                        tooltip: 'Kembali',
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                        onPressed: onBack,
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: onBack == null ? 4 : 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (eyebrow != null) ...[
                            Text(
                              eyebrow!.toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xFFC3D2F5),
                                fontSize: 11,
                                letterSpacing: 3.2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                          ],
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: actions.length >= 2 ? 20 : 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFC3D2F5),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (actions.isNotEmpty)
                    IconTheme(
                      data: const IconThemeData(color: Colors.white),
                      child: Row(mainAxisSize: MainAxisSize.min, children: actions),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderWaveClipper extends CustomClipper<Path> {
  _HeaderWaveClipper({required this.minRightY});
  final double minRightY;

  @override
  Path getClip(Size s) {
    final left = s.height * 0.88;
    final right = math.min(s.height * 0.92, math.max(minRightY, s.height * 0.54));
    final control = s.height * 1.12;
    return Path()
      ..lineTo(0, left)
      ..quadraticBezierTo(s.width * 0.45, control, s.width, right)
      ..lineTo(s.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(_HeaderWaveClipper old) => old.minRightY != minRightY;
}

/// Tombol aksi melayang bergradasi kapsul yang selaras dengan [LiquidButton].
class GradientFab extends StatelessWidget {
  const GradientFab({
    super.key,
    required this.onPressed,
    this.icon = Icons.add_rounded,
    this.label,
    this.tooltip,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String? label;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Container(
      height: 50,
      decoration: BoxDecoration(
        gradient: AppTheme.gradient,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onPressed,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: label == null ? 14 : 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 22),
                if (label != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    label!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// Dekorasi kartu lembut dengan sudut membulat dan bayangan navy halus.
BoxDecoration softCardDecoration(BuildContext context, {double radius = 16}) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;
  return BoxDecoration(
    color: isDark ? theme.colorScheme.surfaceContainerHigh : Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: isDark
          ? theme.dividerColor.withValues(alpha: 0.5)
          : const Color(0xFFE2E8F0),
    ),
    boxShadow: [
      BoxShadow(
        color: AppTheme.primary.withValues(alpha: isDark ? 0.18 : 0.06),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ],
  );
}
