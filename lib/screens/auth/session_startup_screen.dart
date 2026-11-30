import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pallijob/screens/dashboard/dashboard.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/web_startup.dart';
import 'package:pallijob/widgets/pallijob_brand.dart';

import 'account_recovery.dart';
import 'auth_screen.dart';
import 'email_verification_screen.dart';
import 'google_auth_service.dart';
import 'profile_requirements.dart';
import 'welcome_screen.dart';

const _sessionTimeout = Duration(seconds: 15);

enum SessionDestination {
  student,
  employer,
  completeProfile,
  completeStudentProfile,
  completeEmployerProfile,
}

enum _Verification { checking, verified, unverified, unavailable }

typedef VerificationClaim = ({bool verified, String? email});

class SessionStartupScreen extends StatefulWidget {
  const SessionStartupScreen({
    super.key,
    this.authChanges = _authChanges,
    this.loadRole,
    this.validateSession = _validateSession,
    this.signOut = _signOut,
    this.emailClaim = _emailClaim,
    this.syncProfileEmail = _syncProfileEmail,
  });

  final Future<Stream<String?>> Function() authChanges;
  final Future<SessionDestination?> Function(String uid)? loadRole;
  final Future<bool> Function(String uid) validateSession;
  final Future<void> Function(String uid) signOut;
  final Future<VerificationClaim> Function(String uid, bool refresh) emailClaim;
  final Future<void> Function(String uid, String email) syncProfileEmail;

  @override
  State<SessionStartupScreen> createState() => _SessionStartupScreenState();
}

class _SessionStartupScreenState extends State<SessionStartupScreen> {
  StreamSubscription<String?>? _subscription;
  Timer? _initialStateTimer;
  late final AppLifecycleListener _lifecycle;
  bool _loading = true;
  bool _reportedUsable = false;
  bool _failed = false;
  String? _activeUid;
  SessionDestination? _destination;
  GoogleLinkedProfile? _existingProfile;
  String? _fullName;
  bool _authRouteOpen = false;
  String? _observedUid;
  String? _loginRole;
  int _navigationVersion = 0;
  int _restoreAttempt = 0;
  int _connectionAttempt = 0;
  int _claimAttempt = 0;
  _Verification _verification = _Verification.checking;
  Future<bool>? _claimCheck;
  bool _forceChecking = false;
  bool _pendingTokenEvent = false;
  String? _syncedEmail;
  bool get _hasRole =>
      _destination == SessionDestination.student ||
      _destination == SessionDestination.employer ||
      _destination == SessionDestination.completeStudentProfile ||
      _destination == SessionDestination.completeEmployerProfile;

  bool get _isEmployer =>
      _destination == SessionDestination.employer ||
      _destination == SessionDestination.completeEmployerProfile;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _revalidate);
    _connect();
  }

  Future<void> _connect() async {
    final attempt = ++_connectionAttempt;
    try {
      _initialStateTimer?.cancel();
      await _subscription?.cancel();
      if (kIsWeb) markWebStartup('auth-restore-start');
      final changes = await widget.authChanges().timeout(_sessionTimeout);
      if (!mounted || attempt != _connectionAttempt) return;
      // Bound the initial wait while leaving later events subscribed.
      var receivedInitialState = false;
      _subscription = changes.listen(
        (uid) {
          _observedUid = uid;
          final initial = !receivedInitialState;
          receivedInitialState = true;
          if (kIsWeb && initial) markWebStartup('auth-state-restored');
          _initialStateTimer?.cancel();
          // The form verifies the selected role and handles profile creation
          // before granting access for an interactive sign-in.
          if (!initial && uid != null && uid == _activeUid) {
            if (_hasRole) {
              if (_claimCheck != null) {
                _pendingTokenEvent = true;
              } else {
                _checkEmailVerification(uid);
              }
            }
          } else if (initial || !_authRouteOpen || _activeUid != null) {
            _restore(uid);
          }
        },
        onError: (Object error) {
          receivedInitialState = true;
          _initialStateTimer?.cancel();
          _showRestoreError();
        },
      );
      if (!receivedInitialState) {
        _initialStateTimer = Timer(_sessionTimeout, _showRestoreError);
      }
    } on Exception {
      if (mounted && attempt == _connectionAttempt) _showRestoreError();
    }
  }

  Future<void> _restore(String? uid) async {
    final loginRole = uid == null
        ? switch (_destination) {
            SessionDestination.student ||
            SessionDestination.completeStudentProfile => 'Student',
            SessionDestination.employer ||
            SessionDestination.completeEmployerProfile => 'Employer',
            _ => _loginRole,
          }
        : null;
    _authRouteOpen = loginRole != null;
    final attempt = ++_restoreAttempt;
    _resetClaim();
    setState(() {
      _activeUid = uid;
      _loginRole = loginRole;
      _destination = null;
      _fullName = null;
      _loading = uid != null;
      _failed = false;
    });
    if (uid == null) return;

    try {
      final loadRole = widget.loadRole;
      final result = loadRole == null
          ? await _loadProfile(uid)
          : (destination: await loadRole(uid), profile: null);
      final destination = result.destination;
      if (!mounted || attempt != _restoreAttempt) return;
      if (destination == null) {
        await _restore(null);
      } else {
        _openSession(uid, destination, profile: result.profile);
      }
    } on Exception {
      if (mounted && attempt == _restoreAttempt) _showRestoreError();
    }
  }

  void _openSession(
    String uid,
    SessionDestination destination, {
    GoogleLinkedProfile? profile,
    String? fullName,
  }) {
    ++_restoreAttempt;
    _resetClaim();
    setState(() {
      _activeUid = uid;
      _destination = destination;
      _existingProfile = profile;
      _fullName = profile?.fullName ?? fullName;
      _loginRole = null;
      _authRouteOpen = false;
      _loading = false;
      _failed = false;
    });
    if (_hasRole) _checkEmailVerification(uid);
  }

  void _onAuthenticated(String uid, String role) {
    // Reload persisted profile state so a callback cannot skip onboarding.
    _restore(uid);
  }

  void _onCompleteProfile(String uid, String role, String? fullName) {
    if (_observedUid != null && _observedUid != uid) return;
    final destination = switch (role) {
      'student' => SessionDestination.student,
      'employer' => SessionDestination.employer,
      _ => null,
    };
    if (destination == null ||
        (_activeUid == uid && _destination == destination)) {
      return;
    }
    // The form validated the active UID and either read a complete server
    // profile or awaited its commit. Email verification still runs here.
    _openSession(uid, destination, fullName: fullName);
  }

  String? _prefillName(String? uid) {
    if (uid == null || widget.loadRole != null) return null;
    final user = FirebaseAuth.instance.currentUser;
    return user?.uid == uid ? user?.displayName : null;
  }

  Future<void> _signOutOfProfile(String uid) async {
    await widget.signOut(uid);
    if (!mounted || (_observedUid != null && _observedUid != uid)) return;

    // The interactive form may still own this session, so its auth event
    // alone is insufficient to discard the incomplete-profile route.
    _navigationVersion++;
    _observedUid = null;
    _loginRole = null;
    await _restore(null);
  }

  void _onAuthRouteChanged(bool open) {
    _authRouteOpen = open;
    final uid = _observedUid;
    if (!open && _activeUid == null && uid != null) _restore(uid);
  }

  void _showRestoreError() {
    ++_restoreAttempt;
    _resetClaim();
    setState(() {
      _destination = null;
      _loading = false;
      _failed = true;
    });
  }

  Future<void> _revalidate() async {
    final uid = _activeUid;
    if (uid == null || _destination == null) return;

    try {
      final valid = await widget.validateSession(uid);
      if (!mounted || _activeUid != uid) return;
      if (!valid) {
        await _restore(null);
      } else if (_hasRole) {
        await _checkEmailVerification(uid, refresh: true);
      }
    } on Exception {
      if (mounted && _activeUid == uid && _hasRole) {
        _resetClaim();
        setState(() => _verification = _Verification.unavailable);
      }
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _initialStateTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  User _userForVerification(String uid) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != uid) {
      throw const FormatException('Session changed');
    }
    return user;
  }

  void _resetClaim() {
    ++_claimAttempt;
    _claimCheck = null;
    _forceChecking = false;
    _syncedEmail = null;
    _pendingTokenEvent = false;
    _verification = _Verification.checking;
  }

  Future<bool> _checkEmailVerification(String uid, {bool refresh = false}) {
    if (_claimCheck case final inFlight?) {
      if (!refresh || _forceChecking) return inFlight;
    }
    final attempt = ++_claimAttempt;
    _forceChecking = refresh;
    final check = _readClaim(uid, refresh, attempt);
    _claimCheck = check;
    return check;
  }

  Future<bool> _readClaim(String uid, bool refresh, int attempt) async {
    bool isCurrent() =>
        mounted && _activeUid == uid && attempt == _claimAttempt;
    try {
      final claim = await widget
          .emailClaim(uid, refresh)
          .timeout(_sessionTimeout);
      if (!isCurrent()) return false;
      setState(() {
        _verification = claim.verified
            ? _Verification.verified
            : _Verification.unverified;
      });
      final email = claim.email;
      if (claim.verified && email != null && email != _syncedEmail) {
        _syncedEmail = email;
        unawaited(_syncClaimEmail(uid, email));
      }
      return claim.verified;
    } on FirebaseAuthException catch (error) {
      if (isCurrent()) {
        if (_invalidSession(error)) {
          try {
            await _signOutOfProfile(uid);
          } on Exception {
            if (isCurrent()) {
              setState(() => _verification = _Verification.unavailable);
            }
          }
        } else {
          setState(() => _verification = _Verification.unavailable);
        }
      }
      return false;
    } on Exception {
      if (isCurrent()) {
        setState(() => _verification = _Verification.unavailable);
      }
      return false;
    } finally {
      if (isCurrent()) {
        _claimCheck = null;
        _forceChecking = false;
        final pending = _pendingTokenEvent;
        _pendingTokenEvent = false;
        if (pending && _verification != _Verification.unavailable) {
          _checkEmailVerification(uid);
        }
      }
    }
  }

  Future<void> _syncClaimEmail(String uid, String email) async {
    try {
      await widget.syncProfileEmail(uid, email).timeout(_sessionTimeout);
    } on Exception {
      if (mounted && _activeUid == uid && _syncedEmail == email) {
        _syncedEmail = null; // Retry synchronization on the next claim check.
      }
    }
  }

  void _reportUsable() {
    if (!mounted || _reportedUsable) return;
    _reportedUsable = true;
    markWebStartup('usable');
  }

  @override
  Widget build(BuildContext context) {
    final uid = _activeUid;
    final canEnterVerifiedSession =
        _hasRole && _verification == _Verification.verified;
    final openingDashboard =
        canEnterVerifiedSession &&
        (_destination == SessionDestination.student ||
            _destination == SessionDestination.employer);
    if (kIsWeb &&
        !_reportedUsable &&
        !_loading &&
        !openingDashboard &&
        (!_hasRole || _verification != _Verification.checking)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_loading || (_hasRole && _verification == _Verification.checking)) {
          return;
        }
        _reportUsable();
      });
    }
    return MaterialApp(
      // Discard the entire route stack on logout or account changes.
      key: ValueKey((
        _navigationVersion,
        canEnterVerifiedSession,
        _destination,
        _destination == null ? null : _activeUid,
      )),
      debugShowCheckedModeBanner: false,
      title: 'PalliJob',
      theme: OceanBlue.lightTheme(),
      home: switch (_destination) {
        _ when _hasRole && _verification == _Verification.unavailable =>
          Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Could not check verification. / 인증 상태를 확인하지 못했습니다.',
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _verification = _Verification.checking);
                      _checkEmailVerification(uid!, refresh: true);
                    },
                    child: const Text('Retry verification / 다시 시도'),
                  ),
                  TextButton(
                    onPressed: () => _signOutOfProfile(uid!),
                    child: const Text('Sign out / 로그아웃'),
                  ),
                ],
              ),
            ),
          ),
        _ when _hasRole && _verification == _Verification.checking =>
          const PalliJobSplash(message: 'Checking email verification'),
        _ when _hasRole && !canEnterVerifiedSession => Builder(
          builder: (screenContext) => EmailVerificationScreen(
            resend: () =>
                _userForVerification(uid!)
                    .sendEmailVerification()
                    .timeout(_sessionTimeout),
            check: () => _checkEmailVerification(uid!, refresh: true),
            signOut: () => _signOutOfProfile(uid!),
            correctEmail: () => showAccountRecovery(
              screenContext,
              isEmployer: _isEmployer,
              correctEmail: true,
            ),
          ),
        ),
        SessionDestination.student ||
        SessionDestination.employer => buildDashboard(
          isEmployer: _isEmployer,
          sessionManaged: true,
          fullName: _fullName,
          onNameSaved: (name) {
            if (mounted && _activeUid == uid) setState(() => _fullName = name);
          },
          onReady: _reportUsable,
        ),
        SessionDestination.completeStudentProfile => AuthScreen(
          role: 'Student',
          profileSetupUid: uid,
          profileRoleLocked: true,
          existingProfile: _existingProfile,
          prefillName: _prefillName(uid),
          onAuthenticated: _onAuthenticated,
          onCompleteProfile: _onCompleteProfile,
          onProfileSignOut: _signOutOfProfile,
        ),
        SessionDestination.completeEmployerProfile => AuthScreen(
          role: 'Employer',
          profileSetupUid: uid,
          profileRoleLocked: true,
          existingProfile: _existingProfile,
          prefillName: _prefillName(uid),
          onAuthenticated: _onAuthenticated,
          onCompleteProfile: _onCompleteProfile,
          onProfileSignOut: _signOutOfProfile,
        ),
        _ when _loading => const PalliJobSplash(
          message: 'Restoring session / 로그인 확인 중',
        ),
        _ when _failed => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Could not restore your session.\n로그인 상태를 확인하지 못했습니다.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _loading = true;
                        _failed = false;
                      });
                      _connect();
                    },
                    child: const Text('Retry / 다시 시도'),
                  ),
                ],
              ),
            ),
          ),
        ),
        _ when _loginRole != null => AuthScreen(
          role: _loginRole!,
          startWithLogin: true,
          onAuthenticated: _onAuthenticated,
          onCompleteProfile: _onCompleteProfile,
          onProfileSignOut: _signOutOfProfile,
          onBack: () {
            setState(() => _loginRole = null);
            _onAuthRouteChanged(false);
          },
        ),
        _ => WelcomeScreen(
          profileSetupUid: _destination == SessionDestination.completeProfile
              ? _activeUid
              : null,
          onAuthRouteChanged: _onAuthRouteChanged,
          prefillName: _prefillName(uid),
          onAuthenticated: _onAuthenticated,
          onCompleteProfile: _onCompleteProfile,
          onProfileSignOut: _signOutOfProfile,
        ),
      },
    );
  }
}

Future<void> _signOut(String uid) async {
  await signOutPalliJob(expectedUid: uid);
}

Future<Stream<String?>> _authChanges() async {
  final auth = FirebaseAuth.instance;
  if (kIsWeb) await auth.setPersistence(Persistence.LOCAL);
  // Wait for Firebase's initial event, which comes after restoring credentials.
  return auth.idTokenChanges().map((user) => user?.uid);
}

Future<bool> _validateSession(String uid) async {
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null || user.uid != uid) return false;

  try {
    final token = await user.getIdToken().timeout(_sessionTimeout);
    if (auth.currentUser?.uid != uid) return false;
    if (token != null) return true;
    await signOutPalliJob(expectedUid: uid);
    return false;
  } on FirebaseAuthException catch (error) {
    if (!_invalidSession(error)) rethrow;
    if (auth.currentUser?.uid == uid) {
      await signOutPalliJob(expectedUid: uid);
    }
    return false;
  }
}

Future<({SessionDestination? destination, GoogleLinkedProfile? profile})>
_loadProfile(String uid) async {
  final auth = FirebaseAuth.instance;
  if (!await _validateSession(uid)) return (destination: null, profile: null);

  final profile = await FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .get(const GetOptions(source: Source.server))
      .timeout(_sessionTimeout);
  if (auth.currentUser?.uid != uid) return (destination: null, profile: null);

  final data = profile.data();
  final destination = sessionDestinationForProfile(data);
  if (destination != null) {
    return (
      destination: destination,
      profile: data == null ? null : GoogleLinkedProfile.fromData(data),
    );
  }

  // The existing login flow rejects profiles without a supported role.
  await signOutPalliJob(expectedUid: uid);
  return (destination: null, profile: null);
}

SessionDestination? sessionDestinationForProfile(Map<String, dynamic>? data) {
  if (data == null) return SessionDestination.completeProfile;
  switch (data['role']) {
    case 'student':
      return completeUserProfile(data)
          ? SessionDestination.student
          : SessionDestination.completeStudentProfile;
    case 'employer':
      return completeUserProfile(data)
          ? SessionDestination.employer
          : SessionDestination.completeEmployerProfile;
  }

  return null;
}

bool _invalidSession(FirebaseAuthException error) => const {
  'invalid-user-token',
  'user-token-expired',
  'user-disabled',
  'user-not-found',
}.contains(error.code);

Future<VerificationClaim> _emailClaim(String uid, bool refresh) async {
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null || user.uid != uid) {
    throw const FormatException('Session changed');
  }
  if (refresh) await user.reload().timeout(_sessionTimeout);
  final active = auth.currentUser;
  if (active == null || active.uid != uid) {
    throw const FormatException('Session changed');
  }
  final token = await active.getIdTokenResult(refresh);
  if (auth.currentUser?.uid != uid) {
    throw const FormatException('Session changed');
  }
  final email = token.claims?['email'];
  return (
    verified: token.claims?['email_verified'] == true,
    email: email is String ? email : null,
  );
}

Future<void> _syncProfileEmail(String uid, String email) async {
  final profile = FirebaseFirestore.instance.collection('users').doc(uid);
  final snapshot = await profile.get(const GetOptions(source: Source.server));
  if (FirebaseAuth.instance.currentUser?.uid == uid &&
      snapshot.exists &&
      snapshot.data()?['email'] != email) {
    await profile.update({'email': email});
  }
}
