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
                child: IgnorePointer(
                  child: ColoredBox(
                    color: OceanBlue.background,
                    child: Image.asset(
                      'assets/dashboard/seoul-atmosphere.webp',
                      excludeFromSemantics: true,
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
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
                style: const TextStyle(
                  color: OceanBlue.primary,
                  decoration: TextDecoration.underline,
                  decorationColor: Color(0x8077A9F7),
                  decorationThickness: 1.5,
                ),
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: OceanBlue.cardRadius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x16345D99),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x08345D99),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: const Color(0xF7FFFFFF),
        shape: OceanBlue.cardShape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: OceanBlue.cardRadius,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFF3F8FF), Color(0xFFE0EDFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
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
                const Icon(
                  Icons.chevron_right,
                  size: 17,
                  color: OceanBlue.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
