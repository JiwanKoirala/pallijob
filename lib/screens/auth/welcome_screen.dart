import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pallijob/screens/auth/auth_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/widgets/pallijob_brand.dart';
import 'package:pallijob/widgets/ocean_page_frame.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    this.onAuthenticated,
    this.onCompleteProfile,
    this.prefillName,
    this.onAuthRouteChanged,
    this.profileSetupUid,
    this.onProfileSignOut,
  });

  final void Function(String uid, String role)? onAuthenticated;
  final ValueChanged<bool>? onAuthRouteChanged;
  final String? profileSetupUid;
  final String? prefillName;
  final void Function(String uid, String role, String? fullName)?
  onCompleteProfile;
  final Future<void> Function(String uid)? onProfileSignOut;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _signingOut = false;

  Future<void> _signOutOfProfile() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await widget.onProfileSignOut!(widget.profileSetupUid!);
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not sign out. Please try again. / 로그아웃하지 못했습니다. 다시 시도해 주세요.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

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
                            onPressed: _signingOut
                                ? null
                                : () => _openAuth(context, role: 'Student'),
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
                            onPressed: _signingOut
                                ? null
                                : () => _openAuth(context, role: 'Employer'),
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
                        if (widget.profileSetupUid != null &&
                            widget.onProfileSignOut != null) ...[
                          const SizedBox(height: 14),
                          TextButton.icon(
                            onPressed: _signingOut ? null : _signOutOfProfile,
                            icon: const Icon(Icons.logout_rounded),
                            label: const Text('Sign out / 로그아웃'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ).withOceanPageFrame(),
    );
  }

  Future<void> _openAuth(BuildContext context, {required String role}) async {
    widget.onAuthRouteChanged?.call(true);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthScreen(
          role: role,
          startWithLogin: widget.onAuthenticated != null || kIsWeb,
          onAuthenticated: widget.onAuthenticated,
          onCompleteProfile: widget.onCompleteProfile,
          prefillName: widget.prefillName,
          profileSetupUid: widget.profileSetupUid,
          onProfileSignOut: widget.onProfileSignOut,
        ),
      ),
    );
    if (context.mounted) widget.onAuthRouteChanged?.call(false);
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) =>
      const PalliJobWordmark(height: 52, maxWidth: 290);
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
          DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: OceanBlue.primary.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: const PalliJobBrandMark(size: 156),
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
