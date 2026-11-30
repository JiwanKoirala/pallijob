import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'profile_requirements.dart';

class GoogleAuthIdentity {
  const GoogleAuthIdentity({required this.uid, this.email, this.displayName});

  final String uid;
  final String? email;
  final String? displayName;
}

class GoogleLinkedProfile {
  const GoogleLinkedProfile({
    required this.role,
    this.fullName,
    this.businessName,
  });

  factory GoogleLinkedProfile.fromData(Map<String, dynamic> data) =>
      GoogleLinkedProfile(
        role: data['role'] is String ? data['role'] as String : null,
        fullName: hasRequiredProfileText(data['fullName'])
            ? data['fullName'] as String
            : null,
        businessName: hasRequiredProfileText(data['businessName'])
            ? data['businessName'] as String
            : null,
      );

  final String? role;
  final String? fullName;
  final String? businessName;
  bool get isComplete => completeUserProfile({
    'role': role,
    'fullName': fullName,
    'businessName': businessName,
  });
}

Future<bool> linkGoogleProviderToExistingUid({
  required String expectedUid,
  required String? Function() currentUid,
  required Future<void> Function() reauthenticate,
  required Future<bool> Function() link,
}) async {
  await reauthenticate();
  if (currentUid() != expectedUid) {
    throw const FormatException('The signed-in account changed.');
  }
  final linked = await link();
  if (currentUid() != expectedUid) {
    throw const FormatException('The signed-in account changed.');
  }
  return linked;
}

abstract interface class GoogleAuthService {
  Future<GoogleAuthIdentity?> signIn();

  Future<GoogleLinkedProfile?> loadProfile(String uid);

  Future<void> createProfile({
    required String uid,
    required String role,
    required String fullName,
    required String? email,
    required String? businessName,
  });

  Future<String> completeExistingProfile({
    required String uid,
    required String role,
    required String fullName,
    required String? businessName,
  });

  Future<bool> linkCurrentUser({required String password});

  bool isLinked(User user);
}

class FirebaseGoogleAuthService implements GoogleAuthService {
  FirebaseGoogleAuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  static final instance = FirebaseGoogleAuthService();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  Future<void>? _googleInitialization;

  Future<void> _initializeGoogle() =>
      _googleInitialization ??= GoogleSignIn.instance.initialize();

  @override
  Future<GoogleAuthIdentity?> signIn() async {
    if (kIsWeb) {
      final result = await _auth.signInWithPopup(GoogleAuthProvider());
      final user = result.user;
      if (user == null) return null;
      return GoogleAuthIdentity(
        uid: user.uid,
        email: user.email,
        displayName: user.displayName,
      );
    }

    await _initializeGoogle();
    GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    }

    final credential = _credentialForGoogleAccount(account);
    final result = await _auth.signInWithCredential(credential);
    final user = result.user;
    if (user == null) return null;
    return GoogleAuthIdentity(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName ?? account.displayName,
    );
  }

  @override
  Future<GoogleLinkedProfile?> loadProfile(String uid) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) {
      throw const FormatException('The signed-in account changed.');
    }
    final snapshot = await _firestore
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));
    if (_auth.currentUser?.uid != uid) {
      throw const FormatException('The signed-in account changed.');
    }
    if (!snapshot.exists) return null;
    return GoogleLinkedProfile.fromData(snapshot.data()!);
  }

  @override
  Future<void> createProfile({
    required String uid,
    required String role,
    required String fullName,
    required String? email,
    required String? businessName,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) {
      throw const FormatException('The signed-in account changed.');
    }
    final reference = _firestore.collection('users').doc(uid);
    var alreadyExists = false;
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(reference);
      alreadyExists = existing.exists;
      if (alreadyExists) return;
      final profile = <String, Object>{
        'role': role,
        'fullName': fullName,
        'createdAt': FieldValue.serverTimestamp(),
      };
      final authEmail = user.email;
      if (email != null && email.trim().isNotEmpty && email == authEmail) {
        profile['email'] = email;
      }
      if (role == 'employer' && businessName != null) {
        profile['businessName'] = businessName;
      }
      transaction.set(reference, profile);
    });
    if (_auth.currentUser?.uid != uid) {
      throw const FormatException('The signed-in account changed.');
    }
    if (alreadyExists) throw const GoogleProfileAlreadyExists();
  }

  @override
  Future<String> completeExistingProfile({
    required String uid,
    required String role,
    required String fullName,
    required String? businessName,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) {
      throw const FormatException('The signed-in account changed.');
    }
    final reference = _firestore.collection('users').doc(uid);
    var savedName = fullName;
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(reference);
      final data = existing.data();
      if (!existing.exists || data == null || data['role'] != role) {
        throw const FormatException('The existing profile role changed.');
      }
      final patch = <String, Object>{};
      final currentName = data['fullName'];
      savedName = hasRequiredProfileText(currentName)
          ? currentName as String
          : fullName;
      if (savedName != currentName) patch['fullName'] = savedName;
      if (role == 'employer') {
        final currentBusiness = data['businessName'];
        if (!hasRequiredProfileText(currentBusiness)) {
          if (businessName == null || !hasRequiredProfileText(businessName)) {
            throw const FormatException('Business name is required.');
          }
          patch['businessName'] = businessName;
        }
      }
      if (!completeUserProfile({...data, ...patch})) {
        throw const FormatException('Required profile information is missing.');
      }
      if (patch.isEmpty) return;
      transaction.update(reference, patch);
    });
    if (_auth.currentUser?.uid != uid) {
      throw const FormatException('The signed-in account changed.');
    }
    return savedName;
  }

  @override
  Future<bool> linkCurrentUser({required String password}) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null || user.uid.isEmpty) {
      throw const FormatException('Sign in before connecting Google.');
    }
    if (!user.providerData.any(
      (provider) => provider.providerId == 'password',
    )) {
      throw const FormatException(
        'Password authentication is required to connect Google.',
      );
    }
    final uid = user.uid;
    return linkGoogleProviderToExistingUid(
      expectedUid: uid,
      currentUid: () => _auth.currentUser?.uid,
      reauthenticate: () async {
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: user.email!, password: password),
        );
      },
      link: () async {
        if (kIsWeb) {
          final result = await user.linkWithPopup(GoogleAuthProvider());
          return result.user?.uid == uid;
        }

        await _initializeGoogle();
        GoogleSignInAccount account;
        try {
          account = await GoogleSignIn.instance.authenticate();
        } on GoogleSignInException catch (error) {
          if (error.code == GoogleSignInExceptionCode.canceled ||
              error.code == GoogleSignInExceptionCode.interrupted) {
            return false;
          }
          rethrow;
        }
        final credential = _credentialForGoogleAccount(account);
        final result = await user.linkWithCredential(credential);
        return result.user?.uid == uid;
      },
    );
  }

  @override
  bool isLinked(User user) =>
      user.providerData.any((provider) => provider.providerId == 'google.com');
}

OAuthCredential _credentialForGoogleAccount(GoogleSignInAccount account) {
  final idToken = account.authentication.idToken;
  if (idToken == null || idToken.isEmpty) {
    throw FirebaseAuthException(
      code: 'invalid-credential',
      message: 'Google did not return an ID token. Check OAuth configuration.',
    );
  }
  return GoogleAuthProvider.credential(idToken: idToken);
}

class GoogleProfileAlreadyExists implements Exception {
  const GoogleProfileAlreadyExists();
}

Future<void> signOutPalliJob({String? expectedUid}) async {
  final currentUser = FirebaseAuth.instance.currentUser;
  if (expectedUid != null && currentUser?.uid != expectedUid) return;
  await FirebaseAuth.instance.signOut();
  if (kIsWeb) return;
  try {
    await (FirebaseGoogleAuthService.instance._googleInitialization ??=
        GoogleSignIn.instance.initialize());
    await GoogleSignIn.instance.signOut();
  } on Exception {
    // Firebase has already cleared the active session.
  }
}
