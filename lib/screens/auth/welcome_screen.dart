import 'package:flutter/material.dart';
import 'package:pallijob/screens/auth/auth_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 360 ? 20.0 : 28.0;

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Container(
                    width: 480,
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 24,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _BrandHeader(),
                        const SizedBox(height: 32),
                        const _WelcomeArtwork(),
                        const SizedBox(height: 28),
                        Text(
                          'Good work starts here.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: OceanBlue.navy,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Find the right part-time job in Korea.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: OceanBlue.muted, height: 1.5),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () =>
                                _openAuth(context, role: 'Student'),
                            icon: const Icon(Icons.school_outlined),
                            label: const Text('Continue as Student'),
                            style: FilledButton.styleFrom(
                              backgroundColor: OceanBlue.primary,
                              foregroundColor: OceanBlue.surface,
                              minimumSize: const Size(0, 60),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: OceanBlue.controlRadius,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _openAuth(context, role: 'Employer'),
                            icon: const Icon(Icons.business_outlined),
                            label: const Text('고용주로 계속하기'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: OceanBlue.primary,
                              side: const BorderSide(color: OceanBlue.primary),
                              minimumSize: const Size(0, 60),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: OceanBlue.controlRadius,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openAuth(BuildContext context, {required String role}) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => AuthScreen(role: role)));
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: OceanBlue.primary,
            borderRadius: OceanBlue.controlRadius,
          ),
          child: const Icon(
            Icons.work_outline_rounded,
            color: OceanBlue.surface,
            size: 25,
          ),
        ),
        const SizedBox(width: 12),
        const Flexible(
          child: Text(
            'PalliJob',
            style: TextStyle(
              color: OceanBlue.navy,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),
        ),
      ],
    );
  }
}

class _WelcomeArtwork extends StatelessWidget {
  const _WelcomeArtwork();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: OceanBlue.selection,
                borderRadius: OceanBlue.cardRadius,
              ),
            ),
          ),
          Container(
            width: 116,
            height: 116,
            decoration: BoxDecoration(
              color: OceanBlue.primary,
              borderRadius: BorderRadius.circular(36),
              boxShadow: [
                BoxShadow(
                  color: OceanBlue.primary.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: const Icon(
              Icons.work_outline_rounded,
              color: OceanBlue.surface,
              size: 58,
            ),
          ),
          Positioned(
            top: 28,
            right: 34,
            child: _ArtworkBadge(
              icon: Icons.location_on_outlined,
              color: OceanBlue.primary,
            ),
          ),
          Positioned(
            bottom: 26,
            left: 22,
            child: _ArtworkBadge(
              icon: Icons.check_circle_outline_rounded,
              color: OceanBlue.navy,
              backgroundColor: OceanBlue.amber,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArtworkBadge extends StatelessWidget {
  const _ArtworkBadge({
    required this.icon,
    required this.color,
    this.backgroundColor = OceanBlue.surface,
  });

  final IconData icon;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: OceanBlue.navy.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(icon, color: color, size: 25),
    );
  }
}
