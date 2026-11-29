import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pallijob/l10n/role_aware_strings.dart';
import 'package:pallijob/widgets/pallijob_brand.dart';

const _requestTimeout = Duration(seconds: 20);
const _neutralResetErrors = {'user-not-found', 'user-disabled'};

Future<void> requestPasswordReset(String email) async {
  try {
    await FirebaseAuth.instance
        .sendPasswordResetEmail(email: email)
        .timeout(_requestTimeout);
  } on FirebaseAuthException catch (error) {
    if (!_neutralResetErrors.contains(error.code)) rethrow;
  }
}

Future<void> requestEmailCorrection(String email, String password) async {
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  final original = user?.email;
  if (user == null ||
      original == null ||
      !user.providerData.any((provider) => provider.providerId == 'password')) {
    throw const FormatException('Password authentication is required');
  }
  final reauthenticated = await user
      .reauthenticateWithCredential(
        EmailAuthProvider.credential(email: original, password: password),
      )
      .timeout(_requestTimeout);
  if (reauthenticated.user?.uid != user.uid ||
      auth.currentUser?.uid != user.uid) {
    throw const FormatException('The active session changed');
  }
  await user.verifyBeforeUpdateEmail(email).timeout(_requestTimeout);
}

Future<void> showAccountRecovery(
  BuildContext context, {
  required bool isEmployer,
  bool correctEmail = false,
  String initialEmail = '',
  Future<void> Function(String)? reset,
  Future<void> Function(String, String)? correct,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AccountRecoveryDialog(
      strings: RoleAwareStrings(isEmployer: isEmployer),
      correctEmail: correctEmail,
      initialEmail: initialEmail,
      reset: reset ?? requestPasswordReset,
      correct: correct ?? requestEmailCorrection,
    ),
  );
}

Future<void> showSignInEmailManagement(
  BuildContext context, {
  required bool isEmployer,
}) async {
  final strings = RoleAwareStrings(isEmployer: isEmployer);
  final user = FirebaseAuth.instance.currentUser;
  if (user?.providerData.any((provider) => provider.providerId == 'password') ==
      true) {
    await showAccountRecovery(
      context,
      isEmployer: isEmployer,
      correctEmail: true,
      initialEmail: user?.email ?? '',
    );
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          const PalliJobBrandMark(size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              strings.text(
                english: 'Manage sign-in email',
                korean: '로그인 이메일 관리',
              ),
            ),
          ),
        ],
      ),
      content: Text(
        strings.text(
          english: 'This account signs in with Google. Manage its email address in your Google Account settings.',
          korean: '이 계정은 Google로 로그인합니다. Google 계정 설정에서 이메일 주소를 관리해 주세요.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.text(english: 'Close', korean: '닫기')),
        ),
      ],
    ),
  );
}

class AccountRecoveryDialog extends StatefulWidget {
  const AccountRecoveryDialog({
    super.key,
    required this.strings,
    required this.correctEmail,
    required this.initialEmail,
    required this.reset,
    required this.correct,
  });

  final RoleAwareStrings strings;
  final bool correctEmail;
  final String initialEmail;
  final Future<void> Function(String) reset;
  final Future<void> Function(String, String) correct;

  @override
  State<AccountRecoveryDialog> createState() => _AccountRecoveryDialogState();
}

class _AccountRecoveryDialogState extends State<AccountRecoveryDialog> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  String _text(String english, String korean) =>
      widget.strings.text(english: english, korean: korean);

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _sent || !_form.currentState!.validate()) return;
    final email = _email.text.trim();
    final password = _password.text;
    _password.clear();
    setState(() {
      _busy = true;
      _error = null;
    });
    String? errorMessage;
    try {
      if (widget.correctEmail) {
        await widget.correct(email, password);
      } else {
        await widget.reset(email);
      }
    } on FirebaseAuthException catch (error) {
      errorMessage = switch (error.code) {
        _
            when !widget.correctEmail &&
                _neutralResetErrors.contains(error.code) =>
          null,
        'network-request-failed' => _text(
          'Check your connection and try again.',
          '인터넷 연결을 확인해 주세요.',
        ),
        'too-many-requests' => _text(
          'Too many requests. Wait before retrying.',
          '요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.',
        ),
        _ => _failure,
      };
    } on Exception {
      errorMessage = _failure;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _sent = errorMessage == null;
        _error = errorMessage;
      });
    }
  }

  String get _failure => widget.correctEmail
      ? _text(
          'Could not request a change. Check your password and new email.',
          '비밀번호와 새 이메일을 확인해 주세요.',
        )
      : _text(
          'Could not send the request. Try again later.',
          '요청하지 못했습니다. 잠시 후 다시 시도해 주세요.',
        );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      scrollable: true,
      title: Row(
        children: [
          const PalliJobBrandMark(size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.correctEmail
                  ? _text('Change sign-in email', '로그인 이메일 변경')
                  : _text('Reset password', '비밀번호 재설정'),
            ),
          ),
        ],
      ),
      content: _sent
          ? Text(
              widget.correctEmail
                  ? _text(
                      'Open the link sent to your new email. Then return and check verification or sign in with your new address.',
                      '새 이메일의 인증 링크를 연 후 인증을 확인하거나 새 주소로 로그인하세요.',
                    )
                  : _text(
                      'If the account is eligible, a reset link will arrive by email.',
                      '재설정 가능한 계정이라면 이메일로 링크가 전송됩니다.',
                    ),
            )
          : Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: widget.correctEmail
                          ? _text('New email', '새 이메일')
                          : _text('Email', '이메일'),
                    ),
                    validator: (value) =>
                        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(value?.trim() ?? '')
                        ? null
                        : _text(
                            'Enter a valid email address.',
                            '올바른 이메일 주소를 입력해 주세요.',
                          ),
                  ),
                  if (widget.correctEmail) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      enabled: !_busy,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: _text('Current password', '현재 비밀번호'),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? _text(
                              'Enter your current password.',
                              '현재 비밀번호를 입력해 주세요.',
                            )
                          : null,
                    ),
                  ],
                  if (_error case final error?)
                    Semantics(liveRegion: true, child: Text(error)),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(_sent ? _text('Done', '완료') : _text('Cancel', '취소')),
        ),
        if (!_sent)
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(
              _busy ? _text('Sending…', '전송 중…') : _text('Send link', '링크 보내기'),
            ),
          ),
      ],
    ),
  );
}
