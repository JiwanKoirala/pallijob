import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pallijob/l10n/role_aware_strings.dart';
import 'package:pallijob/theme/ocean_blue.dart';

import 'google_auth_service.dart';

Future<void> showGoogleAccountLinkDialog(
  BuildContext context, {
  required bool isEmployer,
  GoogleAuthService? service,
}) async {
  final strings = RoleAwareStrings(isEmployer: isEmployer);
  final authService = service ?? FirebaseGoogleAuthService.instance;
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  if (authService.isLinked(user)) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          strings.text(
            english: 'Google is already connected.',
            korean: 'Google 계정이 이미 연결되어 있습니다.',
          ),
        ),
      ),
    );
    return;
  }
  if (!user.providerData.any((provider) => provider.providerId == 'password')) {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          strings.text(english: 'Google account', korean: 'Google 계정'),
        ),
        content: Text(
          strings.text(
            english: 'This account does not have a password sign-in method. Manage its Google credentials with Google.',
            korean: '이 계정에는 비밀번호 로그인이 연결되어 있지 않습니다. Google에서 Google 계정 정보를 관리해 주세요.',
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
    return;
  }
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        _GoogleAccountLinkDialog(isEmployer: isEmployer, service: authService),
  );
}

class _GoogleAccountLinkDialog extends StatefulWidget {
  const _GoogleAccountLinkDialog({
    required this.isEmployer,
    required this.service,
  });

  final bool isEmployer;
  final GoogleAuthService service;

  @override
  State<_GoogleAccountLinkDialog> createState() =>
      _GoogleAccountLinkDialogState();
}

class _GoogleAccountLinkDialogState extends State<_GoogleAccountLinkDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  RoleAwareStrings get _strings =>
      RoleAwareStrings(isEmployer: widget.isEmployer);

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final password = _password.text;
    _password.clear();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final linked = await widget.service.linkCurrentUser(password: password);
      if (!mounted) return;
      if (linked) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _strings.text(
                english: 'Google is now connected.',
                korean: 'Google 계정이 연결되었습니다.',
              ),
            ),
          ),
        );
      } else {
        setState(() {
          _busy = false;
          _error = _strings.text(
            english: 'Google connection was cancelled.',
            korean: 'Google 계정 연결이 취소되었습니다.',
          );
        });
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = switch (error.code) {
          'wrong-password' || 'invalid-credential' => _strings.text(
            english: 'The password did not match this PalliJob account.',
            korean: 'PalliJob 비밀번호가 올바르지 않습니다.',
          ),
          'credential-already-in-use' => _strings.text(
            english: 'That Google account belongs to another Firebase account. Accounts were not merged.',
            korean: '해당 Google 계정은 다른 Firebase 계정에 연결되어 있습니다. 계정을 병합하지 않았습니다.',
          ),
          'account-exists-with-different-credential' => _strings.text(
            english: 'That Google account belongs to another Firebase account. Accounts were not merged.',
            korean: '해당 Google 계정은 다른 Firebase 계정에 연결되어 있습니다. 계정을 병합하지 않았습니다.',
          ),
          'provider-already-linked' => _strings.text(
            english: 'Google is already connected.',
            korean: 'Google 계정이 이미 연결되어 있습니다.',
          ),
          'requires-recent-login' => _strings.text(
            english: 'Please sign in to PalliJob again, then retry.',
            korean: 'PalliJob에 다시 로그인한 다음 재시도해 주세요.',
          ),
          'network-request-failed' => _strings.text(
            english: 'Check your internet connection and try again.',
            korean: '네트워크 연결을 확인한 다음 재시도해 주세요.',
          ),
          _ => _strings.text(
            english: 'Could not connect Google. Please retry.',
            korean: 'Google 계정을 연결하지 못했습니다. 다시 시도해 주세요.',
          ),
        };
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _strings.text(
          english: 'Could not connect Google. Please retry.',
          korean: 'Google 계정을 연결하지 못했습니다. 다시 시도해 주세요.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = _strings;
    return AlertDialog(
      title: Text(strings.text(english: 'Connect Google', korean: 'Google 연결')),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.text(
                english: 'Confirm your PalliJob password, then choose the Google account to link. Your existing Firebase UID and data will remain with this account.',
                korean: 'PalliJob 비밀번호를 확인한 뒤 연결할 Google 계정을 선택하세요. 기존 Firebase UID와 데이터는 이 계정에 유지됩니다.',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('google-link-password'),
              controller: _password,
              obscureText: true,
              enabled: !_busy,
              autofocus: true,
              decoration: InputDecoration(
                labelText: strings.text(
                  english: 'PalliJob password',
                  korean: 'PalliJob 비밀번호',
                ),
                border: const OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? strings.text(
                      english: 'Enter your password.',
                      korean: '비밀번호를 입력해 주세요.',
                    )
                  : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(strings.text(english: 'Cancel', korean: '취소')),
        ),
        FilledButton(
          onPressed: _busy ? null : _connect,
          style: FilledButton.styleFrom(
            backgroundColor: OceanBlue.primary,
            foregroundColor: OceanBlue.surface,
          ),
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  strings.text(
                    english: 'Continue with Google',
                    korean: 'Google로 계속하기',
                  ),
                ),
        ),
      ],
    );
  }
}
