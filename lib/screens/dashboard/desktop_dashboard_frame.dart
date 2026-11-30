import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pallijob/theme/ocean_blue.dart';

/// Keeps the primary dashboard at a readable width before adding side content.
class DesktopDashboardFrame extends StatelessWidget {
  const DesktopDashboardFrame({
    super.key,
    required this.mobileWidth,
    required this.leading,
    required this.trailing,
    required this.builder,
  });

  final double mobileWidth;
  final Widget leading;
  final Widget trailing;
  final Widget Function(BuildContext context, bool desktop) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Browser zoom changes the available logical width. Increased system
        // text size also needs room before side panels can be displayed.
        final desktop =
            constraints.maxWidth >= 1100 &&
            MediaQuery.textScalerOf(context).scale(14) <= 20;
        final expanded = constraints.maxWidth >= 1400;
        final mainWidth = desktop
            ? (expanded ? 680.0 : 600.0)
            : math.min(
                constraints.maxWidth,
                constraints.maxWidth >= 768 ? 640.0 : mobileWidth,
              );
        final sideWidth = expanded ? 310.0 : 220.0;
        final gap = expanded ? 28.0 : 12.0;
        final fullHeight = expanded && constraints.maxHeight >= 680;

        return Stack(
          fit: StackFit.expand,
          children: [
            if (desktop)
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _KoreanLandscape(expanded)),
                ),
              ),
            Center(
              key: const ValueKey('dashboard-columns'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (desktop) ...[
                    _SidePanel(
                      width: sideWidth,
                      top: fullHeight ? 102 : 52,
                      child: leading,
                    ),
                    SizedBox(width: gap),
                  ],
                  // Preserve the job feed's existing stream subscription and
                  // the scrollable's state when either side panel is inserted.
                  SizedBox(
                    key: const ValueKey('dashboard-center'),
                    width: mainWidth,
                    child: builder(context, desktop),
                  ),
                  if (desktop) ...[
                    SizedBox(width: gap),
                    _SidePanel(
                      width: sideWidth,
                      top: fullHeight ? 130 : 52,
                      child: trailing,
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SidePanel extends StatelessWidget {
  const _SidePanel({
    required this.width,
    required this.top,
    required this.child,
  });

  final double width;
  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: SingleChildScrollView(
      primary: false,
      padding: EdgeInsets.fromLTRB(4, top, 4, 32),
      child: child,
    ),
  );
}

class DashboardBrandPanel extends StatelessWidget {
  const DashboardBrandPanel({
    super.key,
    required this.heading,
    required this.accent,
    required this.description,
    required this.shortcuts,
  });

  final String heading;
  final String accent;
  final String description;
  final List<Widget> shortcuts;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'PALLIJOB',
          style: TextStyle(
            color: OceanBlue.navy,
            fontSize: 12,
            letterSpacing: 3,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        Text.rich(
          TextSpan(
            text: heading,
            children: [
              TextSpan(
                text: accent,
                style: const TextStyle(color: OceanBlue.primary),
              ),
            ],
          ),
          style: TextStyle(
            color: OceanBlue.ink,
            height: 1.08,
            fontSize: constraints.maxWidth >= 280 ? 48 : 33,
            letterSpacing: -0.9,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          description,
          style: const TextStyle(
            color: OceanBlue.muted,
            fontSize: 16,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 28),
        ...shortcuts,
      ],
    ),
  );
}

class DashboardShortcut extends StatelessWidget {
  const DashboardShortcut({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    elevation: 2,
    shadowColor: OceanBlue.navy.withValues(alpha: 0.13),
    color: OceanBlue.surface,
    shape: OceanBlue.cardShape,
    child: InkWell(
      onTap: onTap,
      borderRadius: OceanBlue.cardRadius,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: OceanBlue.background,
                borderRadius: OceanBlue.controlRadius,
              ),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(icon, color: OceanBlue.primary, size: 21),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: OceanBlue.navy,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      color: OceanBlue.muted,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 17, color: OceanBlue.primary),
          ],
        ),
      ),
    ),
  );
}

/// Artwork stays in the deferred dashboard code and has no asset requests.
class _KoreanLandscape extends CustomPainter {
  const _KoreanLandscape(this.expanded);

  final bool expanded;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF5F9FF), Color(0xFFDFECFE)],
        ).createShader(bounds),
    );
    final wing = math.min(size.width * .27, 480.0);
    final sky = Paint()..color = const Color(0xFFDCEAFE);
    canvas.drawOval(Rect.fromLTWH(-wing * .58, -110, wing * 1.6, 210), sky);
    canvas.drawOval(
      Rect.fromLTWH(size.width - wing * .67, -100, wing * 1.28, 260),
      sky,
    );
    _landscape(canvas, size, wing, false);
    _landscape(canvas, size, wing, true);
    if (!expanded) return;
    _lattice(canvas, const Offset(50, 55));
    _lattice(canvas, Offset(size.width - 66, size.height - 145));
    _roof(canvas, Offset(size.width, 20));
    _skyline(canvas, Offset(0, size.height - 95));
    _blossoms(canvas, Offset(0, size.height - 55));
  }

  void _landscape(Canvas canvas, Size size, double width, bool right) {
    canvas.save();
    if (right) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final bottom = size.height;
    final depth = math.min(145.0, bottom * .28);
    for (var band = 0; band < 3; band++) {
      final rise = depth * (1 - band * .20);
      canvas.drawPath(
        Path()
          ..moveTo(0, bottom - rise)
          ..cubicTo(
            width * .42,
            bottom - rise * 1.4,
            width * .48,
            bottom - rise * .18,
            width,
            bottom - rise * .14,
          )
          ..quadraticBezierTo(
            width * 1.14,
            bottom - rise * .08,
            width * 1.2,
            bottom,
          )
          ..lineTo(0, bottom)
          ..close(),
        Paint()..color = OceanBlue.primary.withValues(alpha: .065),
      );
    }
    canvas.restore();
  }

  void _lattice(Canvas canvas, Offset center) {
    final stroke = Paint()
      ..color = const Color(0xFFB9D3F6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, 36, stroke);
    canvas.drawCircle(center, 30, stroke);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    for (var turn = 0; turn < 4; turn++) {
      canvas.drawPath(
        Path()
          ..moveTo(-24, 0)
          ..lineTo(-12, 0)
          ..lineTo(-12, -11)
          ..lineTo(-2, -11)
          ..lineTo(-2, -23)
          ..moveTo(-24, -6)
          ..lineTo(-18, -6)
          ..lineTo(-18, -17)
          ..lineTo(-8, -17),
        stroke,
      );
      canvas.rotate(math.pi / 2);
    }
    canvas.restore();
  }

  void _roof(Canvas canvas, Offset anchor) {
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    final roof = Path()
      ..moveTo(-146, 6)
      ..quadraticBezierTo(-108, 34, 0, -22)
      ..lineTo(0, 33)
      ..quadraticBezierTo(-88, 66, -137, 29)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF8EB3E6));
    final tile = Paint()
      ..color = const Color(0xFF709CD6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < 7; i++) {
      final x = -132.0 + 20 * i;
      final y = 40 - (i - 2) * (i - 2) * 1.25;
      canvas.drawPath(
        Path()
          ..moveTo(x + 9, y - 18)
          ..quadraticBezierTo(x + 6, y - 3, x, y),
        tile,
      );
    }
    canvas.drawLine(const Offset(-79, 45), const Offset(-79, 76), tile);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-89, 76, 20, 26),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF9CBAE6),
    );
    canvas.drawLine(const Offset(-79, 102), const Offset(-79, 116), tile);
    canvas.restore();
  }

  void _skyline(Canvas canvas, Offset baseline) {
    canvas.save();
    canvas.translate(baseline.dx, baseline.dy);
    final building = Paint()..color = const Color(0xFFA8C5EE);
    for (var index = 0; index < 9; index++) {
      final height = 12.0 + (index * 13 % 32);
      canvas.drawRect(
        Rect.fromLTWH(index * 22.0, -height, 17, height),
        building,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(53, 0)
        ..lineTo(58, -67)
        ..lineTo(50, -67)
        ..lineTo(50, -78)
        ..lineTo(57, -81)
        ..lineTo(60, -99)
        ..lineTo(61, -119)
        ..lineTo(63, -99)
        ..lineTo(66, -81)
        ..lineTo(73, -78)
        ..lineTo(73, -67)
        ..lineTo(65, -67)
        ..lineTo(70, 0)
        ..close(),
      building,
    );
    canvas.restore();
  }

  void _blossoms(Canvas canvas, Offset baseline) {
    canvas.save();
    canvas.translate(baseline.dx, baseline.dy);
    canvas.drawPath(
      Path()
        ..moveTo(0, 35)
        ..quadraticBezierTo(33, -8, 111, -14)
        ..moveTo(25, 14)
        ..quadraticBezierTo(37, 1, 40, -23)
        ..moveTo(61, -4)
        ..quadraticBezierTo(91, -1, 125, 14),
      Paint()
        ..color = const Color(0xFF7394C3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (final center in const [
      Offset(40, -23),
      Offset(66, -8),
      Offset(111, -14),
      Offset(125, 14),
      Offset(26, 12),
      Offset(85, 0),
    ]) {
      for (var petal = 0; petal < 5; petal++) {
        final angle = petal * math.pi * .4;
        canvas.drawCircle(
          center + Offset(math.cos(angle) * 4, math.sin(angle) * 4),
          3.2,
          Paint()..color = const Color(0xFFFFEFF2),
        );
      }
      canvas.drawCircle(center, 1.7, Paint()..color = const Color(0xFFDDAFC7));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_KoreanLandscape oldDelegate) =>
      oldDelegate.expanded != expanded;
}
