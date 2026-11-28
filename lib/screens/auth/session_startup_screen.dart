import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pallijob/screens/employer/employer_dashboard_screen.dart';
import 'package:pallijob/screens/student/student_dashboard_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';

import 'auth_screen.dart';
import 'welcome_screen.dart';

const _sessionTimeout = Duration(seconds: 15);

enum SessionDestination { student, employer, completeProfile }

class SessionStartupScreen extends StatefulWidget {
  const SessionStartupScreen({
    super.key,
    this.authChanges = _authChanges,
    this.loadRole = _loadRole,
    this.validateSession = _validateSession,
    this.signOut = _signOut,
  });

  final Future<Stream<String?>> Function() authChanges;
  final Future<SessionDestination?> Function(String uid) loadRole;
  final Future<bool> Function(String uid) validateSession;
  final Future<void> Function(String uid) signOut;

  @override
  State<SessionStartupScreen> createState() => _SessionStartupScreenState();
}

class _SessionStartupScreenState extends State<SessionStartupScreen> {
  StreamSubscription<String?>? _subscription;
  Timer? _initialStateTimer;
  late final AppLifecycleListener _lifecycle;
  bool _loading = true;
  bool _failed = false;
  String? _activeUid;
  SessionDestination? _destination;
  bool _authRouteOpen = false;
  String? _observedUid;
  String? _loginRole;
  int _navigationVersion = 0;
  int _restoreAttempt = 0;
  int _connectionAttempt = 0;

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
      final changes = await widget.authChanges().timeout(_sessionTimeout);
      if (!mounted || attempt != _connectionAttempt) return;
      // Bound the initial wait while leaving later events subscribed.
      var receivedInitialState = false;
      _subscription = changes.listen(
        (uid) {
          _observedUid = uid;
          final initial = !receivedInitialState;
          receivedInitialState = true;
          _initialStateTimer?.cancel();
          // The form verifies the selected role and handles profile creation
          // before granting access for an interactive sign-in.
          if (initial || !_authRouteOpen || _activeUid != null) _restore(uid);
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
            SessionDestination.student => 'Student',
            SessionDestination.employer => 'Employer',
            _ => _loginRole,
          }
        : null;
    _authRouteOpen = loginRole != null;
    final attempt = ++_restoreAttempt;
    setState(() {
      _activeUid = uid;
      _loginRole = loginRole;
      _destination = null;
      _loading = uid != null;
      _failed = false;
    });
    if (uid == null) return;

    try {
      final destination = await widget.loadRole(uid);
      if (!mounted || attempt != _restoreAttempt) return;
      if (destination == null) {
        await _restore(null);
      } else {
        _openSession(uid, destination);
      }
    } on Exception {
      if (mounted && attempt == _restoreAttempt) _showRestoreError();
    }
  }

  void _openSession(String uid, SessionDestination destination) {
    ++_restoreAttempt;
    setState(() {
      _activeUid = uid;
      _destination = destination;
      _loginRole = null;
      _authRouteOpen = false;
      _loading = false;
      _failed = false;
    });
  }

  void _onAuthenticated(String uid, String role) => _openSession(
    uid,
    role == 'student'
        ? SessionDestination.student
        : SessionDestination.employer,
  );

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
      if (!await widget.validateSession(uid) && mounted && _activeUid == uid) {
        await _restore(null);
      }
    } on Exception {
      // A temporary connection failure does not sign out a verified session.
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _initialStateTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Discard the entire route stack on logout or account changes.
      key: ValueKey((
        _navigationVersion,
        _destination,
        _destination == null ? null : _activeUid,
      )),
      debugShowCheckedModeBanner: false,
      title: 'PalliJob',
      theme: OceanBlue.lightTheme(),
      home: switch (_destination) {
        SessionDestination.student => const StudentDashboardScreen(
          sessionManaged: true,
        ),
        SessionDestination.employer => const EmployerDashboardScreen(
          sessionManaged: true,
        ),
        _ when _loading => const Scaffold(
          body: Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Restoring session / 로그인 확인 중',
            ),
          ),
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
          onAuthenticated: _onAuthenticated,
          onProfileSignOut: _signOutOfProfile,
        ),
      },
    );
  }
}

Future<void> _signOut(String uid) async {
  final auth = FirebaseAuth.instance;
  if (auth.currentUser?.uid == uid) await auth.signOut();
}

Future<Stream<String?>> _authChanges() async {
  final auth = FirebaseAuth.instance;
  if (kIsWeb) await auth.setPersistence(Persistence.LOCAL);
  // Wait for Firebase's initial event, which comes after restoring credentials.
  return auth.authStateChanges().map((user) => user?.uid).distinct();
}

Future<bool> _validateSession(String uid) async {
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null || user.uid != uid) return false;

  try {
    final token = await user.getIdToken(true).timeout(_sessionTimeout);
    if (auth.currentUser?.uid != uid) return false;
    if (token != null) return true;
    await auth.signOut();
    return false;
  } on FirebaseAuthException catch (error) {
    switch (error.code) {
      case 'invalid-user-token':
      case 'user-token-expired':
      case 'user-disabled':
      case 'user-not-found':
        if (auth.currentUser?.uid == uid) await auth.signOut();
        return false;
      default:
        rethrow;
    }
  }
}

Future<SessionDestination?> _loadRole(String uid) async {
  final auth = FirebaseAuth.instance;
  if (!await _validateSession(uid)) return null;

  final profile = await FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .get(const GetOptions(source: Source.server))
      .timeout(_sessionTimeout);
  if (auth.currentUser?.uid != uid) return null;

  if (!profile.exists) return SessionDestination.completeProfile;
  switch (profile.data()?['role']) {
    case 'student':
      return SessionDestination.student;
    case 'employer':
      return SessionDestination.employer;
  }

  // The existing login flow rejects profiles without a supported role.
  await auth.signOut();
  return null;
}
