import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/widgets/pallijob_brand.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({
    super.key,
    required this.resend,
    required this.check,
    required this.signOut,
    this.correctEmail,
  });

  final Future<void> Function() resend;
  final Future<bool> Function() check;
  final Future<void> Function() signOut;
  final Future<void> Function()? correctEmail;

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _busy = false;
  DateTime? _nextResend;
  Timer? _cooldown;
  String? _message;

  Future<void> _run(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    String? message;
    try {
      message = await action();
    } on Exception {
      message = 'Could not complete the request. Try again. / 다시 시도해 주세요.';
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = message;
        });
      }
    }
  }

  Future<String?> _resend() async {
    _nextResend = DateTime.now().add(const Duration(seconds: 60));
    _cooldown?.cancel();
    _cooldown = Timer(
      const Duration(seconds: 60),
      () => setState(() {
        _nextResend = null;
      }),
    );
    await widget.resend();
    return 'Verification email sent. / 인증 이메일을 보냈습니다.';
  }

  @override
  void dispose() {
    _cooldown?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coolingDown = _nextResend?.isAfter(DateTime.now()) ?? false;
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: AppBar(title: const PalliJobWordmark(height: 32, maxWidth: 160)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Verify your email / 이메일 인증',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Open the verification link in your email, then check your status here.\n이메일의 인증 링크를 연 다음 인증 상태를 확인해 주세요.',
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _run(() async {
                                if (await widget.check()) return null;
                                return 'Email verification is still pending. / 이메일 인증이 아직 완료되지 않았습니다.';
                              }),
                        child: const Text('Check verification / 인증 확인'),
                      ),
                      OutlinedButton(
                        onPressed: _busy || coolingDown
                            ? null
                            : () => _run(_resend),
                        child: Text(
                          coolingDown
                              ? 'Resend available after 60 seconds / 60초 후 다시 보내기'
                              : 'Resend email / 이메일 다시 보내기',
                        ),
                      ),
                      if (widget.correctEmail case final correctEmail?)
                        TextButton(
                          onPressed: _busy ? null : correctEmail,
                          child: const Text(
                            'Change sign-in email / 로그인 이메일 변경',
                          ),
                        ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _run(() async {
                                await widget.signOut();
                                return null;
                              }),
                        child: const Text('Sign out / 로그아웃'),
                      ),
                      if (_message case final message?)
                        Semantics(liveRegion: true, child: Text(message)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
