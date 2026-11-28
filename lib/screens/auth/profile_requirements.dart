// Match Firestore's separator and control whitespace on every Flutter target.
final _profileWhitespace = RegExp(
  r'^[\u0009-\u000D\u0020\u0085\u00A0\u1680\u2000-\u200A\u2028\u2029\u202F\u205F\u3000\uFEFF]*$',
);

bool hasRequiredProfileText(Object? value) =>
    value is String && !_profileWhitespace.hasMatch(value);

bool completeUserProfile(Map<String, dynamic> profile) =>
    hasRequiredProfileText(profile['fullName']) &&
    switch (profile['role']) {
      'student' => true,
      'employer' => hasRequiredProfileText(profile['businessName']),
      _ => false,
    };
