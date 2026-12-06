import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pallijob/l10n/role_aware_strings.dart';
import 'package:pallijob/screens/student/student_job_matching.dart';
import 'package:pallijob/screens/employer/job_posting_terms_fields.dart';
import 'package:pallijob/screens/job_posting_terms.dart';
import 'package:pallijob/screens/job_instance.dart';
import 'package:pallijob/screens/student/student_job_listings_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';

import 'employer_presentation.dart';

class PostJobScreen extends StatefulWidget {
  const PostJobScreen({
    super.key,
    this.createJob,
    this.isReferral = false,
    this.isEmployer = true,
    this.referral,
  });

  final bool isReferral;
  final bool isEmployer;
  final StudentJobListing? referral;

  final Future<void> Function(Map<String, dynamic> fields)? createJob;

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  final _formKey = GlobalKey<FormState>();
  RoleAwareStrings get _strings =>
      RoleAwareStrings(isEmployer: widget.isEmployer);
  String _text(String english, String korean) =>
      _strings.text(english: english, korean: korean);

  late final _titleController = TextEditingController(
    text: widget.referral?.title,
  );
  late final _descriptionController = TextEditingController(
    text: widget.referral?.description,
  );
  late final _locationController = TextEditingController(
    text: widget.referral?.location,
  );
  late final _requirementsController = TextEditingController(
    text: widget.referral?.requirements,
  );
  late final _workplaceController = TextEditingController(
    text: widget.referral?.workplaceName,
  );
  late final _hoursController = TextEditingController(
    text: widget.referral?.workingHours,
  );
  late final _vacanciesController = TextEditingController(
    text: widget.referral?.vacancies?.toString(),
  );
  late final _contactController = TextEditingController(
    text: widget.referral?.employerContact,
  );

  late String? _selectedWorkType = widget.referral?.workType;
  late String? _selectedSchedule = widget.referral?.schedule;
  late final _wageController = TextEditingController(
    text: widget.referral?.hourlyWage?.toString(),
  );
  late final _selectedVisas = {...?widget.referral?.visaRequirements};
  late bool _hasPermission = widget.referral != null;
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _requirementsController.dispose();
    _wageController.dispose();
    _workplaceController.dispose();
    _hoursController.dispose();
    _vacanciesController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: employerAppBar(
        context,
        widget.isReferral ? _strings.referJob : '채용 공고 등록',
        backTooltip: _text('Back', '뒤로'),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 360 ? 20.0 : 28.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                16,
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
                        EmployerFormIntro(
                          title: widget.referral != null
                              ? _text('Edit referral', '추천 공고 수정')
                              : widget.isReferral
                              ? _strings.referJob
                              : '채용 공고 작성',
                          message: _text(
                            'Enter the job details students need to apply.',
                            '학생에게 필요한 공고 정보를 입력해 주세요.',
                          ),
                          icon: Icons.work_outline_rounded,
                        ),
                        const SizedBox(height: 20),
                        EmployerFormHeading(
                          _text('Job information', '공고 기본 정보'),
                        ),
                        const SizedBox(height: 10),
                        _textField(
                          controller: _titleController,
                          label: _text('Job title', '공고 제목'),
                          icon: Icons.work_outline_rounded,
                        ),
                        const SizedBox(height: 16),
                        _textField(
                          controller: _descriptionController,
                          label: _text('Description', '상세 설명'),
                          icon: Icons.subject_rounded,
                          maxLines: 4,
                        ),
                        const SizedBox(height: 16),
                        _textField(
                          controller: _locationController,
                          label: _text('Location', '근무 지역'),
                          icon: Icons.location_on_outlined,
                          textCapitalization: TextCapitalization.words,
                        ),
                        const SizedBox(height: 16),
                        _textField(
                          controller: _requirementsController,
                          label: _text('Requirements', '지원 요건'),
                          icon: Icons.checklist_rounded,
                          maxLines: 4,
                        ),
                        const SizedBox(height: 22),
                        EmployerFormHeading(
                          _text('Working conditions', '근무 조건'),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          key: const ValueKey('post-job-work-type'),
                          initialValue: _selectedWorkType,
                          isExpanded: true,
                          itemHeight: null,
                          decoration: employerField(
                            _text('Work type', '근무 형태'),
                            icon: Icons.work_outline_rounded,
                          ),
                          items: jobWorkTypes
                              .map(
                                (workType) => DropdownMenuItem<String>(
                                  value: workType,
                                  child: Text(_strings.workType(workType)),
                                ),
                              )
                              .toList(growable: false),
                          validator: (value) => value == null
                              ? _text('Select a work type.', '근무 형태를 선택해 주세요.')
                              : null,
                          onChanged: _isLoading
                              ? null
                              : (value) =>
                                    setState(() => _selectedWorkType = value),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String?>(
                          key: const ValueKey('post-job-schedule'),
                          initialValue: _selectedSchedule,
                          isExpanded: true,
                          itemHeight: null,
                          decoration: employerField(
                            _text('Schedule (optional)', '근무 일정 (선택)'),
                            icon: Icons.calendar_today_outlined,
                          ),
                          items: [
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text(_text('None', '선택 안 함')),
                            ),
                            ...jobSchedules.map(
                              (schedule) => DropdownMenuItem<String?>(
                                value: schedule,
                                child: Text(_strings.schedule(schedule)),
                              ),
                            ),
                          ],
                          onChanged: _isLoading
                              ? null
                              : (value) =>
                                    setState(() => _selectedSchedule = value),
                        ),
                        const SizedBox(height: 16),
                        JobPostingTermsFields(
                          wageController: _wageController,
                          isEmployer: widget.isEmployer,
                          wageRequired: widget.isReferral,
                          visas: _selectedVisas,
                          enabled: !_isLoading,
                          onVisaChanged: (code, selected) => setState(() {
                            if (selected) {
                              _selectedVisas.add(code);
                            } else {
                              _selectedVisas.remove(code);
                            }
                          }),
                        ),
                        if (widget.isReferral) ...[
                          const SizedBox(height: 22),
                          _textField(
                            controller: _workplaceController,
                            label: _strings.workplace,
                            icon: Icons.storefront_outlined,
                            maxLength: 120,
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _hoursController,
                            label: _strings.workingHours,
                            icon: Icons.schedule_outlined,
                            maxLength: 200,
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _vacanciesController,
                            label: _strings.vacancies,
                            icon: Icons.people_outline,
                            numeric: true,
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _contactController,
                            label: _strings.employerContact,
                            icon: Icons.contact_phone_outlined,
                            maxLength: 200,
                            helper: _text(
                              'Phone number or email address',
                              '전화번호 또는 이메일 주소',
                            ),
                          ),
                          FormField<bool>(
                            initialValue: _hasPermission,
                            validator: (value) => value == true
                                ? null
                                : _text(
                                    'Confirm permission to continue.',
                                    '공유 허가를 확인해 주세요.',
                                  ),
                            builder: (field) => CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              value: _hasPermission,
                              onChanged: _isLoading
                                  ? null
                                  : (value) {
                                      setState(
                                        () => _hasPermission = value == true,
                                      );
                                      field.didChange(_hasPermission);
                                    },
                              title: Text(
                                _text(
                                  'I have the employer’s permission to share this job and contact information with signed-in PalliJob users.',
                                  '고용주의 허가를 받아 이 공고와 연락처를 PalliJob 로그인 사용자에게 공유합니다.',
                                ),
                              ),
                              subtitle: field.hasError
                                  ? Text(
                                      field.errorText!,
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _isLoading ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: OceanBlue.primary,
                            foregroundColor: OceanBlue.surface,
                            minimumSize: const Size(0, 54),
                            shape: const RoundedRectangleBorder(
                              borderRadius: OceanBlue.controlRadius,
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
                                  widget.referral != null
                                      ? _text('Save changes', '변경 사항 저장')
                                      : widget.isReferral
                                      ? _text('Post referral', '추천 공고 등록')
                                      : '공고 등록',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    int? maxLength,
    String? helper,
    bool numeric = false,
    TextCapitalization textCapitalization = TextCapitalization.sentences,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_isLoading,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: numeric ? TextInputType.number : null,
      minLines: maxLines == 1 ? 1 : maxLines,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return _text('$label is required.', '$label은 필수 입력 항목입니다.');
        }
        if (numeric) {
          final count = int.tryParse(value.trim());
          if (count == null || count < 1 || count > 10000) {
            return _text(
              'Enter a whole number from 1 to 10,000.',
              '1부터 10,000까지의 정수를 입력해 주세요.',
            );
          }
        }
        return null;
      },
      decoration: employerField(
        label,
        icon: icon,
        helper: helper,
        multiline: maxLines > 1,
      ),
    );
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final wage = JobPostingTermsFields.parseWage(_wageController.text);
    final visas = jobVisaCodes.where(_selectedVisas.contains).toList();
    final fields = <String, dynamic>{
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'location': _locationController.text.trim(),
      'requirements': _requirementsController.text.trim(),
      'workType': _selectedWorkType!,
      if (_selectedSchedule != null) 'schedule': _selectedSchedule,
      'hourlyWage': ?wage,
      if (visas.isNotEmpty) 'visaRequirements': visas,
      if (widget.isReferral) ...{
        'workplaceName': _workplaceController.text.trim(),
        'workingHours': _hoursController.text.trim(),
        'vacancies': int.parse(_vacanciesController.text.trim()),
        'employerContact': _contactController.text.trim(),
      },
    };
    setState(() => _isLoading = true);
    try {
      final createJob = widget.createJob;
      final referral = widget.referral;
      if (referral != null) {
        await updateJobInstance(referral.id, referral.createdAtTimestamp, {
          ...fields,
          if (_selectedSchedule == null) 'schedule': FieldValue.delete(),
          if (visas.isEmpty) 'visaRequirements': FieldValue.delete(),
        });
      } else if (createJob == null) {
        if (!await _createJob(fields)) return;
      } else {
        await createJob(fields);
      }

      if (!mounted) return;
      if (widget.isReferral) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              referral == null
                  ? _text('Referral posted.', '추천 공고를 등록했습니다.')
                  : _text('Referral updated.', '추천 공고를 수정했습니다.'),
            ),
          ),
        );
        return;
      }
      _titleController.clear();
      _descriptionController.clear();
      _locationController.clear();
      _requirementsController.clear();
      _wageController.clear();
      setState(() {
        _selectedWorkType = null;
        _selectedSchedule = null;
        _selectedVisas.clear();
      });
      _showMessage('채용 공고가 등록되었습니다.', isError: false);
    } on FirebaseException catch (error) {
      if (!mounted) return;
      _showMessage(
        widget.isReferral
            ? _text(
                'Could not save the referral. Please try again.',
                '추천 공고를 저장하지 못했습니다. 다시 시도해 주세요.',
              )
            : _firebaseErrorMessage(error),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<bool> _createJob(Map<String, dynamic> fields) async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;
    if (user == null) {
      _showMessage(
        widget.isReferral
            ? _text('Sign in to post a referral.', '추천 공고를 등록하려면 로그인해 주세요.')
            : '고용주 계정으로 로그인해 주세요.',
      );
      return false;
    }

    if (widget.isReferral) {
      await FirebaseFirestore.instance.collection('jobs').add({
        ...fields,
        'referralAuthorId': user.uid,
        'permissionToShare': _hasPermission,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    }

    final profile = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (!mounted) return false;
    final profileData = profile.data();
    if (profileData == null || profileData['role'] != 'employer') {
      _showMessage('인증된 고용주 계정만 채용 공고를 등록할 수 있습니다.');
      return false;
    }
    if (auth.currentUser?.uid != user.uid) {
      _showMessage('로그인 세션이 만료되었습니다. 다시 로그인해 주세요.');
      return false;
    }

    final employerDisplayName = employerDisplayNameFromProfile(profileData);
    await FirebaseFirestore.instance.collection('jobs').add({
      ...fields,
      'employerId': user.uid,
      'employerDisplayName': ?employerDisplayName,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return true;
  }

  String _firebaseErrorMessage(FirebaseException error) {
    return switch (error.code) {
      'permission-denied' =>
        '요청이 거부되었습니다. 배포된 Firestore 규칙에서 고용주 프로필 조회와 공고 등록이 허용되는지 확인해 주세요.',
      'unavailable' || 'network-request-failed' =>
        'Firebase에 연결할 수 없습니다. 네트워크를 확인한 후 다시 시도해 주세요.',
      _ => '공고를 등록하지 못했습니다. 다시 시도해 주세요.',
    };
  }

  void _showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? const Color(0xFF9B2C2C) : null,
        ),
      );
  }
}
