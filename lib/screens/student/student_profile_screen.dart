import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pallijob/screens/auth/account_recovery.dart';
import 'package:pallijob/screens/auth/google_account_link.dart';
import 'package:pallijob/screens/auth/profile_requirements.dart';
import 'package:pallijob/theme/ocean_blue.dart';

import 'cv/student_cv_screen.dart';

class StudentProfile {
  const StudentProfile({
    required this.fullName,
    required this.email,
    required this.visaStatus,
    required this.languages,
    this.googleLinked = false,
  });

  final String? fullName;
  final String? email;
  final String visaStatus;
  final List<String> languages;
  final bool googleLinked;
}

abstract interface class StudentProfileService {
  Future<StudentProfile> loadProfile();

  Future<void> saveProfile({
    required String visaStatus,
    required List<String> languages,
    String? fullName,
  });
}

class FirestoreStudentProfileService implements StudentProfileService {
  const FirestoreStudentProfileService();

  @override
  Future<StudentProfile> loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const StudentProfileException(
        'Sign in with a student account to view your profile.',
      );
    }

    final profile = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (profile.data()?['role'] != 'student') {
      throw const StudentProfileException(
        'Only student accounts can view this profile.',
      );
    }
    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw const StudentProfileException(
        'Your session changed. Please sign in again.',
      );
    }

    final data = profile.data()!;
    final languagesValue = data['languages'];
    return StudentProfile(
      fullName: _optionalString(data['fullName']),
      email: _optionalString(data['email']),
      visaStatus: _stringValue(data['visaStatus']),
      languages: languagesValue is List
          ? languagesValue
                .whereType<String>()
                .map((value) => value.trim())
                .where((value) => value.isNotEmpty)
                .toList()
          : const [],
      googleLinked: user.providerData.any(
        (provider) => provider.providerId == 'google.com',
      ),
    );
  }

  @override
  Future<void> saveProfile({
    required String visaStatus,
    required List<String> languages,
    String? fullName,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const StudentProfileException(
        'Sign in with a student account to save your profile.',
      );
    }

    final profileReference = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);
    final profile = await profileReference.get();
    if (profile.data()?['role'] != 'student') {
      throw const StudentProfileException(
        'Only student accounts can edit this profile.',
      );
    }
    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw const StudentProfileException(
        'Your session changed. Please sign in again.',
      );
    }

    await profileReference.update({
      'visaStatus': visaStatus,
      'languages': languages,
      'fullName': ?fullName,
    });
  }

  static String _stringValue(Object? value) {
    return value is String ? value.trim() : '';
  }

  static String? _optionalString(Object? value) {
    final text = _stringValue(value);
    return text.isEmpty ? null : text;
  }
}

class StudentProfileException implements Exception {
  const StudentProfileException(this.message);

  final String message;

  @override
  String toString() => message;
}

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({
    super.key,
    this.profileService = const FirestoreStudentProfileService(),
    this.onNameSaved,
  });

  final StudentProfileService profileService;
  final ValueChanged<String>? onNameSaved;

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _visaStatusController = TextEditingController();
  final _languagesController = TextEditingController();

  StudentProfile? _profile;
  String? _loadError;
  String? _saveError;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _visaStatusController.dispose();
    _languagesController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final profile = await widget.profileService.loadProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _nameController.text = profile.fullName ?? '';
        _visaStatusController.text = profile.visaStatus;
        _languagesController.text = profile.languages.join(', ');
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = _errorMessage(error, loading: true);
        _isLoading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final updatedName = name == (_profile?.fullName ?? '') ? null : name;

    final languages = _parseLanguages(_languagesController.text);
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    final onNameSaved = widget.onNameSaved;
    try {
      await widget.profileService.saveProfile(
        visaStatus: _visaStatusController.text.trim(),
        languages: languages,
        fullName: updatedName,
      );
      if (updatedName != null) onNameSaved?.call(updatedName);
      if (!mounted) return;
      setState(() {
        _profile = StudentProfile(
          fullName: updatedName ?? _profile?.fullName,
          email: _profile?.email,
          googleLinked: _profile?.googleLinked ?? false,
          visaStatus: _visaStatusController.text.trim(),
          languages: languages,
        );
        _isSaving = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Profile updated successfully.')),
        );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saveError = _errorMessage(error, loading: false);
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: AppBar(
        centerTitle: true,
        foregroundColor: OceanBlue.navy,
        title: OceanBlue.appBarTitle('My Profile'),
        actions: [
          IconButton(
            tooltip: 'Change sign-in email',
            onPressed: () =>
                showSignInEmailManagement(context, isEmployer: false),
            icon: const Icon(Icons.alternate_email),
          ),
        ],
        backgroundColor: OceanBlue.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: _isLoading
            ? const _ProfileState(
                loading: true,
                title: 'Loading profile',
                message: 'Please wait while we load your student profile.',
              )
            : _loadError != null
            ? _ProfileState(
                icon: Icons.cloud_off_outlined,
                title: 'Could not load profile',
                message: _loadError!,
                action: TextButton(
                  onPressed: _loadProfile,
                  child: const Text('Retry'),
                ),
              )
            : _buildProfile(),
      ),
    );
  }

  Widget _buildProfile() {
    final profile = _profile!;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _profileHeader(context, profile.fullName),
                const SizedBox(height: 16),
                _sectionHeading(context, 'Account Information'),
                const SizedBox(height: 8),
                _accountCard(context, profile),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const ValueKey('student-google-link'),
                  onPressed: profile.googleLinked
                      ? null
                      : () => showGoogleAccountLinkDialog(
                          context,
                          isEmployer: false,
                        ),
                  icon: Icon(
                    profile.googleLinked
                        ? Icons.verified_outlined
                        : Icons.link_rounded,
                  ),
                  label: Text(
                    profile.googleLinked
                        ? 'Google connected'
                        : 'Connect Google',
                  ),
                ),
                const SizedBox(height: 16),
                _sectionHeading(context, 'Personal Details'),
                const SizedBox(height: 8),
                TextFormField(
                  key: const ValueKey('student-full-name'),
                  controller: _nameController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) =>
                      (value == null || value.isEmpty) &&
                          _profile?.fullName == null
                      ? null
                      : hasRequiredProfileText(value)
                      ? null
                      : 'Enter your name.',
                  onChanged: (_) => _clearSaveError(),
                  decoration: _inputDecoration(
                    label: 'Full Name',
                    hint: 'Enter your name',
                    icon: Icons.person_outline_rounded,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('student-visa-status'),
                  controller: _visaStatusController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Visa status is required.'
                      : null,
                  onChanged: (_) => _clearSaveError(),
                  decoration: _inputDecoration(
                    label: 'Visa Status',
                    hint: 'Enter your current visa status',
                    icon: Icons.badge_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('student-languages'),
                  controller: _languagesController,
                  enabled: !_isSaving,
                  minLines: 2,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.words,
                  validator: _validateLanguages,
                  onChanged: (_) => _clearSaveError(),
                  decoration: _inputDecoration(
                    label: 'Languages',
                    hint: 'For example: English, Korean',
                    icon: Icons.language_rounded,
                    helperText: 'Separate each language with a comma.',
                  ),
                ),
                if (_saveError != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(message: _saveError!),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  key: const ValueKey('save-student-profile'),
                  onPressed: _isSaving ? null : _saveProfile,
                  style: FilledButton.styleFrom(
                    backgroundColor: OceanBlue.primary,
                    foregroundColor: OceanBlue.surface,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: OceanBlue.controlRadius,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            semanticsLabel: 'Saving profile',
                            strokeWidth: 2.5,
                            color: OceanBlue.surface,
                          ),
                        )
                      : const Text('Save Changes'),
                ),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  color: OceanBlue.background,
                  elevation: 0,
                  shape: OceanBlue.cardShape,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(
                      Icons.description_outlined,
                      color: OceanBlue.primary,
                    ),
                    title: const Text(
                      'My CV',
                      style: TextStyle(
                        color: OceanBlue.navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: OceanBlue.primary,
                    ),
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => const StudentCvScreen(),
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
  }

  static Widget _profileHeader(BuildContext context, String? fullName) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 26,
          backgroundColor: OceanBlue.selection,
          foregroundColor: OceanBlue.primary,
          child: Icon(Icons.person_outline_rounded, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fullName ?? 'Student',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: OceanBlue.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: OceanBlue.selection,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Student Account',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: OceanBlue.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _sectionHeading(BuildContext context, String label) {
    return Semantics(
      header: true,
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w700),
      ),
    );
  }

  static Widget _accountCard(BuildContext context, StudentProfile profile) {
    const divider = Divider(
      height: 1,
      indent: 44,
      endIndent: 12,
      color: OceanBlue.border,
    );
    return Card(
      margin: EdgeInsets.zero,
      color: OceanBlue.surface,
      elevation: 0,
      shape: OceanBlue.cardShape,
      child: Column(
        children: [
          _accountRow(
            context,
            icon: Icons.email_outlined,
            label: 'Email',
            value: profile.email ?? 'Not provided',
          ),
          divider,
          _accountRow(
            context,
            icon: Icons.verified_user_outlined,
            label: 'Account Type',
            value: 'Student',
          ),
        ],
      ),
    );
  }

  void _clearSaveError() {
    if (_saveError != null) setState(() => _saveError = null);
  }

  static String? _validateLanguages(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'At least one language is required.';
    }
    if (_parseLanguages(value).any((language) => language.isEmpty)) {
      return 'Enter a language for each comma-separated value.';
    }
    return null;
  }

  static List<String> _parseLanguages(String value) {
    return value.split(',').map((language) => language.trim()).toList();
  }

  static InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    String? helperText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helperText,
      helperMaxLines: 3,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      prefixIcon: Icon(icon, color: OceanBlue.primary, size: 20),
      filled: true,
      fillColor: OceanBlue.surface,
      border: OceanBlue.fieldOutline,
      enabledBorder: OceanBlue.fieldOutline,
      focusedBorder: OceanBlue.focusedFieldOutline,
      errorMaxLines: 4,
    );
  }

  static Widget _accountRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(icon, color: OceanBlue.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelMedium?.copyWith(
                    color: OceanBlue.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: OceanBlue.navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.lock_outline,
            color: OceanBlue.muted,
            size: 16,
            semanticLabel: 'Read only',
          ),
        ],
      ),
    );
  }

  static String _errorMessage(Object error, {required bool loading}) {
    if (error is StudentProfileException) return error.message;
    if (error is FirebaseException && error.code == 'permission-denied') {
      return loading
          ? 'Firestore denied access to this profile. Confirm you are signed in as its owner.'
          : 'Firestore denied this update. Check that the rules allow student profile fields.';
    }
    return loading
        ? 'We could not load your profile. Check your connection and try again.'
        : 'We could not save your profile. Check your connection and try again.';
  }
}

class _ProfileState extends StatelessWidget {
  const _ProfileState({
    required this.title,
    required this.message,
    this.loading = false,
    this.icon,
    this.action,
  });

  final String title;
  final String message;
  final bool loading;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const CircularProgressIndicator(color: OceanBlue.primary)
              else
                Icon(
                  icon ?? Icons.info_outline_rounded,
                  color: OceanBlue.primary,
                  size: 36,
                ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: OceanBlue.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: OceanBlue.muted, height: 1.45),
              ),
              if (action != null) ...[const SizedBox(height: 12), action!],
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3F0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF2C8BE)),
      ),
      child: Semantics(
        liveRegion: true,
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: const Color(0xFF8A3020)),
        ),
      ),
    );
  }
}
