import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pallijob/l10n/role_aware_strings.dart';
import 'package:pallijob/screens/employer/edit_job_screen.dart';
import 'package:pallijob/screens/employer/post_job_screen.dart';
import 'package:pallijob/screens/job_instance.dart';
import 'package:pallijob/screens/student/student_job_listings_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';

import 'employer_presentation.dart';

class ManageJobsScreen extends StatefulWidget {
  const ManageJobsScreen({
    super.key,
    this.jobsStream,
    this.deleteJob,
    this.referralsOnly = false,
  });

  final bool referralsOnly;
  final Stream<List<StudentJobListing>>? jobsStream;
  final Future<void> Function(StudentJobListing job)? deleteJob;

  @override
  State<ManageJobsScreen> createState() => _ManageJobsScreenState();
}

class _ManageJobsScreenState extends State<ManageJobsScreen> {
  late final String? _userId = widget.jobsStream == null
      ? FirebaseAuth.instance.currentUser?.uid
      : null;
  late final Stream<List<StudentJobListing>>? _jobsStream = _createJobsStream();
  final Map<String, String> _pendingStatuses = {};
  RoleAwareStrings get _strings =>
      RoleAwareStrings(isEmployer: !widget.referralsOnly);

  String _text(String en, String ko) => _strings.text(english: en, korean: ko);

  Stream<List<StudentJobListing>>? _createJobsStream() {
    final suppliedStream = widget.jobsStream;
    if (suppliedStream != null) {
      return suppliedStream.map(_sortByCreatedAt);
    }

    final userId = _userId;
    if (userId == null) return null;

    return FirebaseFirestore.instance
        .collection('jobs')
        .where(
          widget.referralsOnly ? 'referralAuthorId' : 'employerId',
          isEqualTo: userId,
        )
        .snapshots()
        .map(
          (snapshot) => _sortByCreatedAt(
            snapshot.docs
                .map(StudentJobListing.fromDocument)
                .toList(growable: true),
          ),
        );
  }

  List<StudentJobListing> _sortByCreatedAt(List<StudentJobListing> jobs) {
    final sortedJobs = jobs.where((job) => job.jobStatus != 'deleted').toList();
    sortedJobs.sort((first, second) {
      final firstDate = first.createdAt;
      final secondDate = second.createdAt;
      if (firstDate == null) return secondDate == null ? 0 : 1;
      if (secondDate == null) return -1;
      return secondDate.compareTo(firstDate);
    });
    return sortedJobs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: employerAppBar(
        context,
        widget.referralsOnly ? _strings.manageReferrals : '채용 공고 관리',
        backTooltip: _text('Back', '뒤로'),
      ),
      body: _jobsStream == null
          ? _ManageJobsState(
              icon: Icons.lock_outline_rounded,
              title: _text('Sign in to view referrals', '로그인 후 공고를 확인할 수 있습니다'),
              message: _text(
                'Your referrals are available when you sign in.',
                '로그인하면 내가 등록한 채용 공고를 확인할 수 있습니다.',
              ),
            )
          : StreamBuilder<List<StudentJobListing>>(
              stream: _jobsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _ManageJobsState(
                    icon: Icons.cloud_off_outlined,
                    title: _text('Could not load referrals', '공고를 불러오지 못했습니다'),
                    message: widget.referralsOnly
                        ? 'Please try again.'
                        : _errorMessage(snapshot.error),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _ManageJobsState(
                    loading: true,
                    title: _text('Loading referrals', '공고를 불러오는 중'),
                    message: _text(
                      'Loading your job referrals.',
                      '등록한 채용 공고를 불러오고 있습니다.',
                    ),
                  );
                }

                final jobs = snapshot.data ?? const <StudentJobListing>[];
                if (jobs.isEmpty) {
                  return _ManageJobsState(
                    icon: Icons.work_outline_rounded,
                    title: _text(
                      'You haven’t referred any jobs yet',
                      '아직 등록한 공고가 없습니다',
                    ),
                    message: _text(
                      'Jobs you refer will appear here.',
                      '새 채용 공고를 등록하면 여기에 표시됩니다.',
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final horizontalPadding = constraints.maxWidth < 360
                        ? 20.0
                        : 28.0;

                    return ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        20,
                        horizontalPadding,
                        32 + MediaQuery.paddingOf(context).bottom,
                      ),
                      itemCount: jobs.length + 1,
                      separatorBuilder: (_, index) =>
                          SizedBox(height: index == 0 ? 16 : 12),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 480),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _text('My Referrals', '내 채용 공고'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        color: OceanBlue.navy,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.5,
                                      ),
                                ),
                              ),
                            ),
                          );
                        }

                        final job = jobs[index - 1];
                        return Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: _EmployerJobCard(
                              job: job,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => StudentJobDetailsScreen(
                                    job: job,
                                    watchUpdates: widget.jobsStream == null,
                                    isEmployerView: !widget.referralsOnly,
                                  ),
                                ),
                              ),
                              onEdit: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => job.isReferral
                                      ? PostJobScreen(
                                          isReferral: true,
                                          isEmployer: !widget.referralsOnly,
                                          referral: job,
                                        )
                                      : EditJobScreen(job: job),
                                ),
                              ),
                              pendingStatus: _pendingStatuses[job.id],
                              strings: _strings,
                              onFill: () => _updateStatus(job, 'filled'),
                              onDelete: () => _confirmDeleteJob(job),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
    );
  }

  String _errorMessage(Object? error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return '공고를 확인할 권한이 없습니다. 고용주 계정으로 로그인했는지, Firestore 공고 조회 규칙이 배포되었는지 확인해 주세요.';
    }
    if (error is FirebaseException &&
        (error.code == 'unavailable' ||
            error.code == 'network-request-failed')) {
      return '인터넷 연결을 확인한 후 다시 시도해 주세요.';
    }
    return '공고를 불러오는 중 문제가 발생했습니다. 잠시 후 다시 시도해 주세요.';
  }

  Future<void> _confirmDeleteJob(StudentJobListing job) async {
    if (_pendingStatuses.containsKey(job.id)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        backgroundColor: OceanBlue.surface,
        surfaceTintColor: Colors.transparent,
        shape: OceanBlue.cardShape,
        title: Text(_text('Delete this listing?', '공고를 삭제하시겠습니까?')),
        content: Text(
          _text(
            'Delete “${job.title}”? This cannot be undone.',
            '"${job.title}" 공고를 삭제하시겠습니까? 삭제한 공고는 복구할 수 없습니다.',
          ),
        ),
        actions: [
          TextButton(
            key: ValueKey('cancel-delete-job-${job.id}'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(_text('Cancel', '취소')),
          ),
          FilledButton(
            key: ValueKey('confirm-delete-job-${job.id}'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF9B2C2C),
              foregroundColor: OceanBlue.surface,
            ),
            child: Text(_text('Delete', '삭제')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _updateStatus(job, 'deleted');
  }

  Future<void> _updateStatus(StudentJobListing job, String status) async {
    if (_pendingStatuses.containsKey(job.id)) return;
    setState(() => _pendingStatuses[job.id] = status);

    try {
      final injectedDelete = widget.deleteJob;
      if (status == 'deleted' && injectedDelete != null) {
        await injectedDelete(job);
      } else {
        await updateJobInstance(job.id, job.createdAtTimestamp, {
          'jobStatus': status,
        });
      }

      if (!mounted) return;
      _showDeleteMessage(
        status == 'deleted'
            ? _text('Listing deleted.', '채용 공고가 삭제되었습니다.')
            : _text('Listing marked as filled.', '채용 공고가 마감되었습니다.'),
        isError: false,
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      if (error.code == 'permission-denied') {
        _showDeleteMessage(
          status == 'deleted'
              ? _text(
                  'You don’t have permission to delete this listing.',
                  '삭제 권한이 없습니다.',
                )
              : _text(
                  'You don’t have permission to close this listing.',
                  '공고를 마감할 권한이 없습니다.',
                ),
          isError: true,
        );
      } else {
        _showStatusError(status);
      }
    } catch (_) {
      if (mounted) _showStatusError(status);
    } finally {
      if (mounted) setState(() => _pendingStatuses.remove(job.id));
    }
  }

  void _showStatusError(String status) {
    _showDeleteMessage(
      status == 'deleted'
          ? _text(
              'Could not delete the listing. Please try again.',
              '공고를 삭제하지 못했습니다. 다시 시도해 주세요.',
            )
          : _text(
              'Could not mark the listing as filled. Please try again.',
              '공고를 마감하지 못했습니다. 다시 시도해 주세요.',
            ),
      isError: true,
    );
  }

  void _showDeleteMessage(String message, {required bool isError}) {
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

class _EmployerJobCard extends StatelessWidget {
  const _EmployerJobCard({
    required this.job,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.pendingStatus,
    required this.onFill,
    required this.strings,
  });

  final StudentJobListing job;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final String? pendingStatus;
  bool get isUpdating => pendingStatus != null;
  final VoidCallback onFill;
  final RoleAwareStrings strings;

  String _text(String en, String ko) => strings.text(english: en, korean: ko);

  @override
  Widget build(BuildContext context) {
    return Card(
      color: OceanBlue.surface,
      elevation: 0,
      shape: OceanBlue.cardShape,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: OceanBlue.navy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (job.isReferral)
                    Chip(label: Text(strings.studentReferral)),
                  if (!job.isActive) Text(_text('Filled', '채용 마감')),
                  const SizedBox(height: 6),
                  Text(
                    job.workType == null
                        ? _text('Work type not specified', '근무 형태 미지정')
                        : strings.workType(job.workType!),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: OceanBlue.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    job.schedule == null
                        ? _text('Schedule not specified', '근무 일정 미지정')
                        : strings.schedule(job.schedule!),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: OceanBlue.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: OceanBlue.primary,
                        size: 17,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          job.location,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: OceanBlue.muted),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: OceanBlue.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    job.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: OceanBlue.muted, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                if (job.isActive)
                  OutlinedButton.icon(
                    onPressed: isUpdating ? null : onFill,
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(_text('Mark as filled', '채용 마감')),
                  ),
                if (job.isActive)
                  OutlinedButton.icon(
                    key: ValueKey('edit-job-${job.id}'),
                    onPressed: isUpdating ? null : onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(_text('Edit', '수정')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OceanBlue.primary,
                      side: const BorderSide(color: OceanBlue.border),
                      minimumSize: const Size(0, 48),
                    ),
                  ),
                TextButton.icon(
                  key: ValueKey('delete-job-${job.id}'),
                  onPressed: isUpdating ? null : onDelete,
                  icon: pendingStatus == 'deleted'
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_outline_rounded),
                  label: Text(
                    pendingStatus == 'deleted'
                        ? _text('Deleting…', '삭제 중…')
                        : _text('Delete', '삭제'),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                    minimumSize: const Size(0, 48),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ManageJobsState extends StatelessWidget {
  const _ManageJobsState({
    required this.title,
    required this.message,
    this.icon,
    this.loading = false,
  });

  final String title;
  final String message;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const CircularProgressIndicator(color: OceanBlue.primary)
              else
                Icon(icon, color: OceanBlue.primary, size: 42),
              const SizedBox(height: 20),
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
            ],
          ),
        ),
      ),
    );
  }
}
