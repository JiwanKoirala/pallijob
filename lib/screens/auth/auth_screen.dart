import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pallijob/l10n/role_aware_strings.dart';
import 'package:pallijob/screens/dashboard/dashboard.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/widgets/pallijob_brand.dart';
import 'package:pallijob/widgets/ocean_page_frame.dart';

import 'account_recovery.dart';
import 'google_auth_service.dart';
import 'profile_requirements.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.role,
    this.startWithLogin = false,
    this.onAuthenticated,
    this.onCompleteProfile,
    this.existingProfile,
    this.prefillName,
    this.profileSetupUid,
    this.profileRoleLocked = false,
    this.onProfileSignOut,
    this.onBack,
    this.googleAuth,
    this.isAuthenticatedUid,
    this.currentUserUid,
    this.currentUserEmail,
  }) : assert(role == 'Student' || role == 'Employer');

  final String role;
  final bool startWithLogin;
  final String? profileSetupUid;
  final GoogleLinkedProfile? existingProfile;
  final String? prefillName;
  final void Function(String uid, String role, String? fullName)?
  onCompleteProfile;
  final bool profileRoleLocked;
  final Future<void> Function(String uid)? onProfileSignOut;
  final VoidCallback? onBack;
  final void Function(String uid, String role)? onAuthenticated;
  final GoogleAuthService? googleAuth;
  final bool Function(String uid)? isAuthenticatedUid;
  final String? Function()? currentUserUid;
  final String? Function()? currentUserEmail;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late bool _isRegistering = _isRepairingProfile || !widget.startWithLogin;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading = false;
  bool _isSigningOut = false;
  bool get _isBusy => _isLoading || _isSigningOut;
  late String? _profileSetupUid = widget.profileSetupUid;
  late String? _selectedProfileRole = widget.profileSetupUid == null
      ? null
      : widget.role;
  late bool _profileRoleLocked = widget.profileRoleLocked;
  late GoogleLinkedProfile? _existingProfile = widget.existingProfile;

  @override
  void initState() {
    super.initState();
    _fullNameController.text = widget.prefillName?.trim() ?? '';
  }

  void _repairExisting(GoogleLinkedProfile profile, String uid) {
    setState(() {
      _existingProfile = profile;
      _profileRoleLocked = true;
      _selectedProfileRole = profile.role == 'student' ? 'Student' : 'Employer';
      _profileSetupUid = uid;
      _isRegistering = true;
    });
  }

  bool get _isRepairingProfile => _profileSetupUid != null;
  bool get _profileRoleConfirmed =>
      !_isRepairingProfile || _selectedProfileRole != null;

  bool get _isStudent => (_selectedProfileRole ?? widget.role) == 'Student';
  RoleAwareStrings get _strings => RoleAwareStrings(isEmployer: !_isStudent);
  GoogleAuthService get _googleAuth =>
      widget.googleAuth ?? FirebaseGoogleAuthService.instance;

  @override
  void dispose() {
    _fullNameController.dispose();
    _businessNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AutofillGroup(
    onDisposeAction: AutofillContextAction.cancel,
    child: PopScope(
      canPop: !_isBusy && !_isRepairingProfile && widget.onBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isBusy && !_isRepairingProfile) widget.onBack?.call();
      },
      child: _buildScreen(context),
    ),
  );

  Widget _buildScreen(BuildContext context) {
    final strings = RoleAwareStrings(isEmployer: !_isStudent);
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: AppBar(
        automaticallyImplyLeading: !_isRepairingProfile,
        foregroundColor: OceanBlue.navy,
        leading:
            !_isRepairingProfile &&
                (widget.onBack != null ||
                    (strings.isEmployer && Navigator.canPop(context)))
            ? IconButton(
                tooltip: strings.isEmployer
                    ? '뒤로'
                    : MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: _isBusy
                    ? null
                    : widget.onBack ?? () => Navigator.maybePop(context),
                icon: const BackButtonIcon(),
              )
            : null,
        title: const PalliJobWordmark(height: 32, maxWidth: 160),
        backgroundColor: OceanBlue.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 360 ? 20.0 : 28.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                12,
                horizontalPadding,
                32,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          color: OceanBlue.surface,
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          shape: OceanBlue.cardShape,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.text(
                                    english: _isRepairingProfile
                                        ? 'Complete your profile'
                                        : _isRegistering
                                        ? 'Create your ${widget.role.toLowerCase()} account'
                                        : 'Welcome back',
                                    korean: _isRepairingProfile
                                        ? '프로필을 완성해 주세요'
                                        : _isRegistering
                                        ? '고용주 계정 만들기'
                                        : '다시 오신 것을 환영합니다',
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        color: OceanBlue.navy,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.5,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  strings.text(
                                    english: _isRepairingProfile
                                        ? 'Your account is signed in. Add the details below to finish setting it up.'
                                        : _isRegistering
                                        ? 'A few details and you’re ready to get started.'
                                        : 'Log in to continue to PalliJob.',
                                    korean: _isRepairingProfile
                                        ? '아래 정보를 입력해 계정 설정을 완료해 주세요.'
                                        : _isRegistering
                                        ? '몇 가지 정보를 입력하고 PalliJob을 시작해 보세요.'
                                        : '로그인하여 PalliJob을 이용해 주세요.',
                                  ),
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: OceanBlue.muted,
                                        height: 1.45,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (!_isRepairingProfile) ...[
                          _ModeSelector(
                            isRegistering: _isRegistering,
                            isEnabled: !_isLoading,
                            onChanged: _setMode,
                            loginLabel: strings.text(
                              english: 'Login',
                              korean: '로그인',
                            ),
                            registerLabel: strings.text(
                              english: 'Register',
                              korean: '회원가입',
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                        if (!_isRepairingProfile) ...[
                          _GoogleContinueButton(
                            busy: _isBusy,
                            onPressed: _continueWithGoogle,
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              const Expanded(child: Divider()),
                              Flexible(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    strings.text(
                                      english: 'or continue with email',
                                      korean: '또는 이메일로 계속하기',
                                    ),
                                    textAlign: TextAlign.center,
                                    softWrap: true,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: OceanBlue.muted),
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],
                        if (_isRepairingProfile && !_profileRoleLocked) ...[
                          Text(
                            strings.text(
                              english: 'Choose your account type',
                              korean: '계정 유형을 선택해 주세요',
                            ),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: OceanBlue.navy,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _profileRoleButton(
                                  label: strings.text(
                                    english: 'Student',
                                    korean: '학생',
                                  ),
                                  role: 'Student',
                                  icon: Icons.school_outlined,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _profileRoleButton(
                                  label: strings.text(
                                    english: 'Employer',
                                    korean: '고용주',
                                  ),
                                  role: 'Employer',
                                  icon: Icons.business_outlined,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],
                        if (_profileRoleConfirmed &&
                            (_isRegistering || _isRepairingProfile) &&
                            _isStudent &&
                            _existingProfile?.fullName == null)
                          _textField(
                            controller: _fullNameController,
                            label: strings.text(
                              english: 'Full name',
                              korean: '성함',
                            ),
                            icon: Icons.person_outline,
                            textCapitalization: TextCapitalization.words,
                            validator: (value) => _required(
                              hasRequiredProfileText(value) ? value : null,
                              strings.text(english: 'Full name', korean: '성함'),
                            ),
                          ),
                        if (_profileRoleConfirmed &&
                            (_isRegistering || _isRepairingProfile) &&
                            !_isStudent) ...[
                          if (_existingProfile?.businessName == null)
                            _textField(
                              controller: _businessNameController,
                              label: strings.text(
                                english: 'Business name',
                                korean: '회사명',
                              ),
                              icon: Icons.business_outlined,
                              textCapitalization: TextCapitalization.words,
                              validator: (value) => _required(
                                hasRequiredProfileText(value) ? value : null,
                                strings.text(
                                  english: 'Business name',
                                  korean: '회사명',
                                ),
                              ),
                            ),
                          if (_existingProfile?.businessName == null &&
                              _existingProfile?.fullName == null)
                            const SizedBox(height: 16),
                          if (_existingProfile?.fullName == null)
                            _textField(
                              controller: _fullNameController,
                              label: strings.text(
                                english: 'Employer full name',
                                korean: '담당자 성함',
                              ),
                              icon: Icons.person_outline,
                              textCapitalization: TextCapitalization.words,
                              validator: (value) => _required(
                                hasRequiredProfileText(value) ? value : null,
                                strings.text(
                                  english: 'Employer full name',
                                  korean: '담당자 성함',
                                ),
                              ),
                            ),
                        ],
                        if (!_isRepairingProfile) ...[
                          if (_isRegistering) const SizedBox(height: 16),
                          _textField(
                            controller: _emailController,
                            label: strings.text(
                              english: 'Email',
                              korean: '이메일',
                            ),
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textCapitalization: TextCapitalization.none,
                            autofillHints: _isRegistering
                                ? const [AutofillHints.email]
                                : const [
                                    AutofillHints.username,
                                    AutofillHints.email,
                                  ],
                            validator: _validateEmail,
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _passwordController,
                            label: strings.text(
                              english: 'Password',
                              korean: '비밀번호',
                            ),
                            icon: Icons.lock_outline,
                            obscureText: !_isPasswordVisible,
                            autofillHints: [
                              _isRegistering
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            suffixIcon: IconButton(
                              tooltip: _isPasswordVisible
                                  ? strings.text(
                                      english: 'Hide password',
                                      korean: '비밀번호 숨기기',
                                    )
                                  : strings.text(
                                      english: 'Show password',
                                      korean: '비밀번호 표시',
                                    ),
                              onPressed: () => setState(
                                () => _isPasswordVisible = !_isPasswordVisible,
                              ),
                              icon: Icon(
                                _isPasswordVisible
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                            validator: _validatePassword,
                          ),
                          if (_isRegistering) ...[
                            const SizedBox(height: 16),
                            _textField(
                              controller: _confirmPasswordController,
                              label: strings.text(
                                english: 'Confirm password',
                                korean: '비밀번호 확인',
                              ),
                              icon: Icons.lock_outline,
                              obscureText: !_isConfirmPasswordVisible,
                              autofillHints: const [AutofillHints.newPassword],
                              suffixIcon: IconButton(
                                tooltip: _isConfirmPasswordVisible
                                    ? strings.text(
                                        english: 'Hide password',
                                        korean: '비밀번호 숨기기',
                                      )
                                    : strings.text(
                                        english: 'Show password',
                                        korean: '비밀번호 표시',
                                      ),
                                onPressed: () => setState(
                                  () => _isConfirmPasswordVisible =
                                      !_isConfirmPasswordVisible,
                                ),
                                icon: Icon(
                                  _isConfirmPasswordVisible
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                              validator: _validateConfirmPassword,
                            ),
                          ],
                        ],
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _isBusy || !_profileRoleConfirmed
                              ? null
                              : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: OceanBlue.primary,
                            foregroundColor: OceanBlue.surface,
                            minimumSize: const Size(0, 56),
                            shape: const RoundedRectangleBorder(
                              borderRadius: OceanBlue.controlRadius,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: OceanBlue.surface,
                                  ),
                                )
                              : Text(
                                  _isRegistering
                                      ? _isRepairingProfile
                                            ? strings.text(
                                                english: 'Save profile',
                                                korean: '프로필 저장',
                                              )
                                            : strings.text(
                                                english: 'Create account',
                                                korean: '계정 만들기',
                                              )
                                      : strings.text(
                                          english: 'Log in',
                                          korean: '로그인',
                                        ),
                                ),
                        ),
                        if (!_isRegistering && !_isRepairingProfile)
                          TextButton(
                            onPressed: _isBusy
                                ? null
                                : () => showAccountRecovery(
                                    context,
                                    isEmployer: strings.isEmployer,
                                    initialEmail: _emailController.text.trim(),
                                  ),
                            child: Text(
                              strings.text(
                                english: 'Forgot password?',
                                korean: '비밀번호를 잊으셨나요?',
                              ),
                            ),
                          ),
                        if (_isRepairingProfile &&
                            widget.onProfileSignOut != null)
                          TextButton.icon(
                            onPressed: _isBusy ? null : _signOutOfProfile,
                            icon: const Icon(Icons.logout_rounded),
                            label: Text(
                              strings.text(english: 'Sign out', korean: '로그아웃'),
                            ),
                          ),
                        const SizedBox(height: 18),
                        Text(
                          strings.text(
                            english: _isRepairingProfile
                                ? 'Your account is safe. You can retry saving your profile.'
                                : _isRegistering
                                ? 'By creating an account, you agree to use PalliJob responsibly.'
                                : 'Use the email address linked to your account.',
                            korean: _isRepairingProfile
                                ? '계정은 안전합니다. 프로필 저장을 다시 시도할 수 있습니다.'
                                : _isRegistering
                                ? '계정을 만들면 PalliJob을 책임감 있게 이용하는 데 동의하게 됩니다.'
                                : '계정에 등록된 이메일 주소를 입력해 주세요.',
                          ),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: OceanBlue.muted, height: 1.4),
                        ),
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

  Widget _profileRoleButton({
    required String label,
    required String role,
    required IconData icon,
  }) {
    final selected = _selectedProfileRole == role;
    return OutlinedButton(
      key: ValueKey('profile-role-$role'),
      onPressed: _isBusy
          ? null
          : () => setState(() => _selectedProfileRole = role),
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? OceanBlue.surface : OceanBlue.primary,
        backgroundColor: selected ? OceanBlue.primary : OceanBlue.surface,
        side: const BorderSide(color: OceanBlue.primary),
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: OceanBlue.controlRadius),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon),
          const SizedBox(width: 6),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }

  Future<void> _continueWithGoogle() async {
    if (_isBusy || _isRepairingProfile) return;
    setState(() => _isLoading = true);
    try {
      final identity = await _googleAuth.signIn();
      if (identity == null) return;
      final profile = await _googleAuth
          .loadProfile(identity.uid)
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      if (profile == null) {
        _fullNameController.text = identity.displayName?.trim() ?? '';
        _emailController.text = identity.email?.trim() ?? '';
        setState(() {
          _profileSetupUid = identity.uid;
          _selectedProfileRole = null;
          _isRegistering = true;
        });
        return;
      }

      final role = profile.role;
      if (role != 'student' && role != 'employer') {
        await signOutPalliJob(expectedUid: identity.uid);
        _showMessage(
          _strings.text(
            english: 'This account has no valid profile role. You have been signed out; contact support.',
            korean: '계정 유형이 올바르지 않아 로그아웃되었습니다. 고객 지원에 문의해 주세요.',
          ),
        );
        return;
      }
      if (!profile.isComplete) {
        _fullNameController.text = identity.displayName?.trim() ?? '';
        _repairExisting(profile, identity.uid);
        return;
      }
      _showSuccess(
        identity.uid,
        authenticatedRole: role,
        fullName: profile.fullName,
        completeProfile: true,
      );
    } on FirebaseAuthException catch (error) {
      debugPrint('PalliJob Google sign-in: ${error.code}');
      _showMessage(_googleAuthErrorMessage(error));
    } on Exception {
      _showMessage(
        _strings.text(
          english: 'Could not complete Google sign-in. Check your connection and try again.',
          korean: 'Google 로그인에 실패했습니다. 네트워크를 확인한 후 다시 시도해 주세요.',
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool obscureText = false,
    List<String>? autofillHints,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_isBusy,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      obscureText: obscureText,
      autofillHints: autofillHints,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: OceanBlue.muted),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: OceanBlue.surface,
        border: OceanBlue.fieldOutline,
        enabledBorder: OceanBlue.fieldOutline,
        focusedBorder: OceanBlue.focusedFieldOutline,
        errorMaxLines: 8,
      ),
    );
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      final lastCharacter = label.runes.last;
      final hasFinalConsonant =
          lastCharacter >= 0xAC00 &&
          lastCharacter <= 0xD7A3 &&
          (lastCharacter - 0xAC00) % 28 != 0;
      return _strings.text(
        english: '$label is required.',
        korean: '$label${hasFinalConsonant ? '은' : '는'} 필수 입력 항목입니다.',
      );
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final requiredError = _required(
      value,
      _strings.text(english: 'Email', korean: '이메일'),
    );
    if (requiredError != null) return requiredError;

    final email = value!.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return _strings.text(
        english: 'Enter a valid email address.',
        korean: '올바른 이메일 주소를 입력해 주세요.',
      );
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final requiredError = _required(
      value,
      _strings.text(english: 'Password', korean: '비밀번호'),
    );
    if (requiredError != null) return requiredError;
    if (_isRegistering && value!.length < 6) {
      return _strings.text(
        english: 'Password must be at least 6 characters.',
        korean: '비밀번호는 6자 이상이어야 합니다.',
      );
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    final requiredError = _required(
      value,
      _strings.text(english: 'Confirm password', korean: '비밀번호 확인'),
    );
    if (requiredError != null) return requiredError;
    if (value != _passwordController.text) {
      return _strings.text(
        english: 'Passwords do not match.',
        korean: '비밀번호가 일치하지 않습니다.',
      );
    }
    return null;
  }

  void _setMode(bool isRegistering) {
    if (_isLoading || _isRegistering == isRegistering) return;
    setState(() {
      _isRegistering = isRegistering;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _signOutOfProfile() async {
    final uid = _profileSetupUid;
    if (uid == null || _isBusy) return;

    setState(() => _isSigningOut = true);
    try {
      await widget.onProfileSignOut!(uid);
    } on Exception {
      _showMessage(
        _strings.text(
          english: 'Could not sign out. Please try again.',
          korean: '로그아웃하지 못했습니다. 다시 시도해 주세요.',
        ),
      );
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  Future<void> _submit() async {
    if (_isBusy) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      if (_isRepairingProfile) {
        final activeUid =
            widget.currentUserUid?.call() ??
            FirebaseAuth.instance.currentUser?.uid;
        final activeEmail =
            widget.currentUserEmail?.call() ??
            FirebaseAuth.instance.currentUser?.email;
        if (activeUid == null || activeUid != _profileSetupUid) {
          setState(() {
            _profileSetupUid = null;
            _isRegistering = false;
          });
          _showMessage(
            _strings.text(
              english:
                  'Your session expired. Log in to continue profile setup.',
              korean: '로그인 세션이 만료되었습니다. 다시 로그인하여 프로필 설정을 완료해 주세요.',
            ),
          );
          return;
        }
        final savedProfile = await _persistProfile(
          activeUid,
          activeEmail ?? _emailController.text.trim().toLowerCase(),
        );
        if (!mounted || savedProfile == null) return;
        _showSuccess(
          activeUid,
          authenticatedRole: savedProfile.role,
          fullName: savedProfile.fullName,
          completeProfile: true,
        );
        return;
      }

      final auth = FirebaseAuth.instance;
      final email = _emailController.text.trim().toLowerCase();

      if (_isRegistering) {
        final credential = await auth.createUserWithEmailAndPassword(
          email: email,
          password: _passwordController.text,
        );
        final user = credential.user;
        if (user == null) {
          _showMessage(
            _strings.text(
              english: 'Your account was created, but could not be loaded. Log in to finish setting up your profile.',
              korean: '계정이 생성되었지만 계정 정보를 불러오지 못했습니다. 다시 로그인하여 프로필 설정을 완료해 주세요.',
            ),
          );
          return;
        }

        TextInput.finishAutofillContext();
        unawaited(_sendInitialVerification(user));
        try {
          await _saveProfile(uid: user.uid, email: email, isNewProfile: true);
        } on FirebaseException {
          if (!mounted) return;
          setState(() => _profileSetupUid = user.uid);
          _showMessage(
            _strings.text(
              english: 'Your account was created, but its profile was not saved. You’re signed in; save your profile below to finish setup.',
              korean: '계정은 생성되었지만 프로필을 저장하지 못했습니다. 로그인된 상태이므로 아래에서 프로필을 저장해 설정을 완료해 주세요.',
            ),
          );
          return;
        }

        if (!mounted) return;
        _showSuccess(user.uid, fullName: _fullNameController.text.trim());
        return;
      }

      final credential = await auth.signInWithEmailAndPassword(
        email: email,
        password: _passwordController.text,
      );
      final user = credential.user;
      if (user == null) {
        _showMessage(
          _strings.text(
            english: 'We could not load your account. Please log in again.',
            korean: '계정 정보를 불러오지 못했습니다. 다시 로그인해 주세요.',
          ),
        );
        return;
      }

      DocumentSnapshot<Map<String, dynamic>> profile;
      try {
        profile = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 15));
      } on Exception {
        if (auth.currentUser?.uid == user.uid) {
          await signOutPalliJob(expectedUid: user.uid);
        }
        _showMessage(
          _strings.text(
            english: 'We could not verify your account role. You have been logged out; please try again later.',
            korean: '계정 유형을 확인하지 못해 로그아웃되었습니다. 잠시 후 다시 시도해 주세요.',
          ),
        );
        return;
      }

      if (!mounted || auth.currentUser?.uid != user.uid) return;

      if (!profile.exists) {
        TextInput.finishAutofillContext();
        setState(() {
          _isRegistering = true;
          _profileSetupUid = user.uid;
          _selectedProfileRole = null;
        });
        _showMessage(
          _strings.text(
            english: 'You’re logged in, but your profile is incomplete. Add your details below to finish setup.',
            korean: '로그인되었지만 프로필 설정이 완료되지 않았습니다. 아래 정보를 입력해 설정을 마무리해 주세요.',
          ),
        );
        return;
      }

      final expectedRole = _isStudent ? 'student' : 'employer';
      final savedRole = profile.data()?['role'];
      if (savedRole != expectedRole) {
        await signOutPalliJob(expectedUid: user.uid);
        final selectedRole = _strings.text(
          english: _isStudent ? 'Student' : 'Employer',
          korean: _isStudent ? 'Student' : '고용주',
        );
        final savedRoleName = switch (savedRole) {
          'student' => _strings.text(english: 'Student', korean: '학생'),
          'employer' => _strings.text(english: 'Employer', korean: '고용주'),
          _ => null,
        };
        _showMessage(
          savedRoleName == null
              ? _strings.text(
                  english: 'This account has no valid role saved. You have been logged out; please contact support.',
                  korean: '계정 유형이 올바르지 않아 로그아웃되었습니다. 고객 지원에 문의해 주세요.',
                )
              : _strings.text(
                  english:
                      'This account is registered as a $savedRoleName. You have been logged out; log in using the $savedRoleName option instead of $selectedRole.',
                  korean:
                      '이 계정은 $savedRoleName 계정입니다. 로그아웃되었습니다. $selectedRole 옵션이 아닌 $savedRoleName 옵션으로 로그인해 주세요.',
                ),
        );
        return;
      }

      if (!mounted) return;
      TextInput.finishAutofillContext();
      _showSuccess(
        user.uid,
        fullName: GoogleLinkedProfile.fromData(profile.data()!).fullName,
      );
    } on FirebaseAuthException catch (error) {
      _showMessage(_authErrorMessage(error));
    } on TimeoutException {
      debugPrint('PalliJob authentication: profile persistence timed out');
      _showMessage(
        _strings.text(
          english: 'Profile save took too long. Check your connection and try again.',
          korean: '프로필 저장 시간이 초과되었습니다. 네트워크를 확인한 후 다시 시도해 주세요.',
        ),
      );
    } on FirebaseException catch (error) {
      debugPrint('PalliJob authentication: Firestore ${error.code}');
      if (_isRepairingProfile && error.code == 'permission-denied') {
        _showMessage(
          _strings.text(
            english: 'Profile save was denied. Sign in again and contact support if it continues.',
            korean: '프로필 저장 권한이 없습니다. 다시 로그인하고 문제가 계속되면 고객 지원에 문의해 주세요.',
          ),
        );
        return;
      }
      _showMessage(
        _strings.text(
          english: _isRepairingProfile
              ? 'We could not save your profile. Your account is still available; check your connection and try again.'
              : 'We could not complete your request. Please try again.',
          korean: _isRepairingProfile
              ? '프로필을 저장하지 못했지만 계정은 사용할 수 있습니다. 네트워크를 확인한 후 다시 시도해 주세요.'
              : '요청을 완료하지 못했습니다. 다시 시도해 주세요.',
        ),
      );
    } catch (error) {
      // Firestore Web can reject a transaction with a JavaScript-wrapped
      // error that does not implement Dart Exception.
      if (!_isRepairingProfile && error is! Exception) rethrow;
      if (_isRepairingProfile) {
        debugPrint('PalliJob authentication: profile persistence failed');
      }
      _showMessage(
        _strings.text(
          english: _isRepairingProfile
              ? 'Could not save your profile. Check your connection and try again.'
              : 'Could not complete your request. Check your connection and try again.',
          korean: _isRepairingProfile
              ? '프로필을 저장하지 못했습니다. 네트워크를 확인한 후 다시 시도해 주세요.'
              : '요청을 완료하지 못했습니다. 네트워크를 확인한 후 다시 시도해 주세요.',
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendInitialVerification(User user) async {
    try {
      await user.sendEmailVerification().timeout(const Duration(seconds: 15));
    } on Exception {
      // The verification screen offers resend if the initial delivery fails.
    }
  }

  Future<GoogleLinkedProfile?> _persistProfile(String uid, String email) async {
    const timeout = Duration(seconds: 15);
    final role = _isStudent ? 'student' : 'employer';
    final name = _fullNameController.text.trim();
    final business = _isStudent ? null : _businessNameController.text.trim();
    if (_profileRoleLocked) {
      final savedName = await _googleAuth
          .completeExistingProfile(
            uid: uid,
            role: role,
            fullName: name,
            businessName: business,
          )
          .timeout(timeout);
      return GoogleLinkedProfile(role: role, fullName: savedName);
    }
    try {
      await _googleAuth
          .createProfile(
            uid: uid,
            role: role,
            fullName: name,
            email: email,
            businessName: business,
          )
          .timeout(timeout);
      return GoogleLinkedProfile(role: role, fullName: name);
    } on GoogleProfileAlreadyExists {
      // A previous attempt or another tab may have committed the profile.
      final existing = await _googleAuth.loadProfile(uid).timeout(timeout);
      if (!mounted) return null;
      if (existing == null) rethrow;
      if (existing.isComplete) return existing;
      if (existing.role != 'student' && existing.role != 'employer') rethrow;
      _repairExisting(existing, uid);
      _showMessage(
        _strings.text(
          english: 'This account already has a role. Fill in the remaining profile details.',
          korean: '이미 계정 유형이 설정되어 있습니다. 나머지 프로필 정보를 입력해 주세요.',
        ),
      );
      return null;
    }
  }

  Future<void> _saveProfile({
    required String uid,
    required String email,
    required bool isNewProfile,
  }) async {
    final profile = <String, Object>{
      'role': _isStudent ? 'student' : 'employer',
      'fullName': _fullNameController.text.trim(),
      'email': email,
    };
    if (isNewProfile) {
      profile['createdAt'] = FieldValue.serverTimestamp();
    }
    if (!_isStudent) {
      profile['businessName'] = _businessNameController.text.trim();
    }
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .set(profile, SetOptions(merge: true));
  }

  void _showSuccess(
    String uid, {
    String? authenticatedRole,
    bool completeProfile = false,
    String? fullName,
  }) {
    final isCurrentUser =
        widget.isAuthenticatedUid?.call(uid) ??
        FirebaseAuth.instance.currentUser?.uid == uid;
    if (_isSigningOut || !isCurrentUser) return;
    final role = authenticatedRole ?? (_isStudent ? 'student' : 'employer');
    final onCompleteProfile = widget.onCompleteProfile;
    if (completeProfile && onCompleteProfile != null) {
      onCompleteProfile(uid, role, fullName);
      return;
    }
    final onAuthenticated = widget.onAuthenticated;
    if (onAuthenticated != null) {
      onAuthenticated(uid, role);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) =>
            buildDashboard(isEmployer: role == 'employer', fullName: fullName),
      ),
      (_) => false,
    );
  }

  String _googleAuthErrorMessage(FirebaseAuthException error) {
    final english = switch (error.code) {
      'popup-closed-by-user' ||
      'cancelled-popup-request' => 'Google sign-in was cancelled.',
      'popup-blocked' =>
        'Allow popups for this site, then try Google sign-in again.',
      'account-exists-with-different-credential' => 'This email already has a PalliJob account. Sign in with that method, then connect Google from your profile.',
      'credential-already-in-use' => 'This Google account belongs to another Firebase account. Accounts were not merged.',
      'network-request-failed' =>
        'Check your internet connection and try again.',
      'operation-not-allowed' =>
        'Google sign-in is not enabled for this app yet.',
      _ => 'Could not sign in with Google. Please try again.',
    };
    final korean = switch (error.code) {
      'popup-closed-by-user' ||
      'cancelled-popup-request' => 'Google 로그인이 취소되었습니다.',
      'popup-blocked' => '이 사이트의 팝업을 허용한 뒤 다시 시도해 주세요.',
      'account-exists-with-different-credential' => '이 이메일은 다른 PalliJob 로그인 방식에 연결되어 있습니다. 해당 방식으로 로그인한 뒤 프로필에서 Google을 연결해 주세요.',
      'credential-already-in-use' =>
        '이 Google 계정은 다른 Firebase 계정에 연결되어 있습니다. 계정을 병합하지 않았습니다.',
      'network-request-failed' => '네트워크 연결을 확인한 후 다시 시도해 주세요.',
      'operation-not-allowed' => '아직 Google 로그인이 활성화되지 않았습니다.',
      _ => 'Google로 로그인하지 못했습니다. 다시 시도해 주세요.',
    };
    return _strings.text(english: english, korean: korean);
  }

  String _authErrorMessage(FirebaseAuthException error) {
    final english = switch (error.code) {
      'email-already-in-use' => 'An account with this email already exists.',
      'invalid-email' => 'Enter a valid email address.',
      'weak-password' =>
        'Choose a stronger password with at least 6 characters.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'The email or password is incorrect.',
      'network-request-failed' =>
        'Check your internet connection and try again.',
      'too-many-requests' => 'Too many attempts. Please wait and try again.',
      _ =>
        'We could not ${_isRegistering ? 'create your account' : 'log you in'}. Please try again.',
    };
    final korean = switch (error.code) {
      'email-already-in-use' => '이미 사용 중인 이메일 주소입니다.',
      'invalid-email' => '올바른 이메일 주소를 입력해 주세요.',
      'weak-password' => '6자 이상의 안전한 비밀번호를 설정해 주세요.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => '이메일 또는 비밀번호가 올바르지 않습니다.',
      'network-request-failed' => '네트워크에 연결할 수 없습니다. 연결 상태를 확인해 주세요.',
      'too-many-requests' => '요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.',
      _ =>
        _isRegistering
            ? '계정을 만들지 못했습니다. 다시 시도해 주세요.'
            : '로그인하지 못했습니다. 다시 시도해 주세요.',
    };
    return _strings.text(english: english, korean: korean);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _GoogleContinueButton extends StatelessWidget {
  const _GoogleContinueButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      key: const ValueKey('continue-with-google'),
      onPressed: busy ? null : onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F1F1F),
        side: const BorderSide(color: Color(0xFF747775)),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      child: busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CustomPaint(painter: _GoogleMarkPainter()),
                ),
                const SizedBox(width: 12),
                const Flexible(
                  child: Text(
                    'Continue with Google',
                    maxLines: 2,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.39;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    const strokeWidth = 3.2;
    const colors = [
      Color(0xFFEA4335),
      Color(0xFFFBBC05),
      Color(0xFF34A853),
      Color(0xFF4285F4),
    ];
    for (var index = 0; index < colors.length; index++) {
      final paint = Paint()
        ..color = colors[index]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        bounds,
        -1.570796 + index * 1.570796,
        1.570796,
        false,
        paint,
      );
    }
    final bar = Paint()..color = colors.first;
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx - 0.2,
        center.dy - strokeWidth / 2,
        radius + 1,
        strokeWidth,
      ),
      bar,
    );
  }

  @override
  bool shouldRepaint(covariant _GoogleMarkPainter oldDelegate) => false;
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({
    required this.isRegistering,
    required this.isEnabled,
    required this.onChanged,
    required this.loginLabel,
    required this.registerLabel,
  });

  final bool isRegistering;
  final bool isEnabled;
  final ValueChanged<bool> onChanged;
  final String loginLabel;
  final String registerLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: OceanBlue.selection,
        borderRadius: OceanBlue.controlRadius,
      ),
      child: Row(
        children: [
          _modeButton(loginLabel, false),
          _modeButton(registerLabel, true),
        ],
      ),
    );
  }

  Widget _modeButton(String label, bool registerMode) {
    final selected = isRegistering == registerMode;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: TextButton(
            onPressed: isEnabled ? () => onChanged(registerMode) : null,
            style: TextButton.styleFrom(
              backgroundColor: selected
                  ? OceanBlue.surface
                  : Colors.transparent,
              minimumSize: const Size(0, 48),
              foregroundColor: selected ? OceanBlue.primary : OceanBlue.muted,
              shape: const RoundedRectangleBorder(
                borderRadius: OceanBlue.controlRadius,
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w600),
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}
