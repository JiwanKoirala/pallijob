import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pallijob/screens/auth/welcome_screen.dart';
import 'package:pallijob/screens/notifications/in_app_notification_service.dart';
import 'package:pallijob/screens/notifications/in_app_notifications_screen.dart';
import 'package:pallijob/screens/student/job_posting_terms_summary.dart';
import 'package:pallijob/screens/student/student_applications_screen.dart';
import 'package:pallijob/screens/student/student_interview_prep_screen.dart';
import 'package:pallijob/screens/student/student_job_listings_screen.dart';
import 'package:pallijob/screens/student/student_profile_screen.dart';
import 'package:pallijob/screens/student/student_work_information_screen.dart';

const _headingColor = Color(0xFF173B27);
const _actionColor = Color(0xFF247545);
const _iconBackground = Color(0xFFEAF4ED);
const _backgroundColor = Color(0xFFF8FBF8);

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({
    super.key,
    this.notificationsService,
    this.latestJobsStream,
    this.signOut,
  });

  final InAppNotificationsService? notificationsService;
  final Stream<List<StudentJobListing>>? latestJobsStream;
  final Future<void> Function()? signOut;

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  static const _previewLimit = 4;
  late final Stream<List<StudentJobListing>> _latestJobs =
      widget.latestJobsStream ?? watchStudentJobs(limit: _previewLimit);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final headingStyle = theme.textTheme.titleMedium?.copyWith(
      color: _headingColor,
      fontWeight: FontWeight.w700,
    );

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'PalliJob',
            style: TextStyle(color: _headingColor, fontWeight: FontWeight.w800),
          ),
        ),
        backgroundColor: _backgroundColor,
        surfaceTintColor: Colors.transparent,
        foregroundColor: _headingColor,
        actions: [
          IconButton(
            tooltip: 'My Profile',
            onPressed: () => _open(const StudentProfileScreen()),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 528),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final gutter = constraints.maxWidth < 400 ? 16.0 : 24.0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(gutter, 4, gutter, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Welcome!', style: headingStyle),
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            onPressed: _openListings,
                            style: FilledButton.styleFrom(
                              backgroundColor: _actionColor,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.search_rounded),
                            label: const Text('Search Jobs'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: StreamBuilder<List<StudentJobListing>>(
                        stream: _latestJobs,
                        builder: (context, snapshot) {
                          final jobs = snapshot.data ?? const [];
                          return ListView(
                            padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 16),
                            children: [
                              const SizedBox(height: 8),
                              _InterviewPrepCard(
                                onTap: () =>
                                    _open(const StudentInterviewPrepScreen()),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      'Latest Jobs',
                                      style: headingStyle,
                                    ),
                                  ),
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: _openListings,
                                        style: TextButton.styleFrom(
                                          foregroundColor: _actionColor,
                                          textStyle:
                                              theme.textTheme.labelMedium,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                        ),
                                        child: const Text(
                                          'See all',
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (snapshot.hasError)
                                const _JobsMessage(
                                  icon: Icons.cloud_off_outlined,
                                  message: 'Could not load jobs.',
                                )
                              else if (snapshot.connectionState ==
                                  ConnectionState.waiting)
                                const Padding(
                                  padding: EdgeInsets.only(top: 16),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: _actionColor,
                                      semanticsLabel: 'Loading jobs',
                                    ),
                                  ),
                                )
                              else if (jobs.isEmpty)
                                const _JobsMessage(
                                  icon: Icons.work_outline_rounded,
                                  message: 'No jobs available yet.',
                                )
                              else
                                for (final job in jobs.take(_previewLimit))
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _LatestJobCard(
                                      job: job,
                                      onTap: () => _open(
                                        StudentJobDetailsScreen(job: job),
                                      ),
                                    ),
                                  ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 66,
        backgroundColor: Colors.white,
        indicatorColor: _iconBackground,
        selectedIndex: 0,
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(color: _headingColor, fontSize: 11, height: 1.1),
        ),
        onDestinationSelected: _openDestination,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.work_outline_rounded),
            selectedIcon: Icon(Icons.work_rounded, color: _actionColor),
            label: 'Jobs',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            label: 'Apps',
            tooltip: 'My Applications',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none_rounded),
            label: 'Alerts',
            tooltip: 'Notifications',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_outline_rounded),
            label: 'Work FAQ',
            tooltip: 'Work Information & FAQ',
          ),
        ],
      ),
    );
  }

  void _open(Widget screen) {
    Navigator.of(context)
        .push<void>(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _openListings() => _open(const StudentJobListingsScreen());

  void _openDestination(int index) {
    switch (index) {
      case 0:
        _openListings();
      case 1:
        _open(const StudentApplicationsScreen());
      case 2:
        _open(
          InAppNotificationsScreen(
            role: InAppNotificationRole.student,
            notificationsService:
                widget.notificationsService ??
                const FirestoreInAppNotificationsService(),
          ),
        );
      case 3:
        _open(const StudentWorkInformationScreen());
    }
  }

  Future<void> _signOut() async {
    try {
      await (widget.signOut ?? FirebaseAuth.instance.signOut)();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not log out. Please try again.')),
      );
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }
}

class _InterviewPrepCard extends StatelessWidget {
  const _InterviewPrepCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      color: _iconBackground,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFD5E7D9)),
      ),
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(10),
                        child: Icon(
                          Icons.record_voice_over_outlined,
                          color: _actionColor,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LEARN & PRACTICE',
                            style: textTheme.labelSmall?.copyWith(
                              color: _actionColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Interview Prep',
                            style: textTheme.titleMedium?.copyWith(
                              color: _headingColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Practice Korean questions and answers for part-time jobs.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF536359),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Start Practicing',
                        style: textTheme.labelLarge?.copyWith(
                          color: _actionColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: _actionColor,
                      size: 16,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LatestJobCard extends StatelessWidget {
  const _LatestJobCard({required this.job, required this.onTap});

  final StudentJobListing job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE5EEE7)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: _headingColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DefaultTextStyle.merge(
                      style: textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF536359),
                      ),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          Text(job.location),
                          if (job.workType case final type?) Text(type),
                          if (job.schedule case final schedule?) Text(schedule),
                        ],
                      ),
                    ),
                    if (job.hourlyWage case final wage?) ...[
                      const SizedBox(height: 6),
                      JobHourlyPay(wage: wage),
                    ],
                    if (job.visaRequirements.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      JobVisaChips(codes: job.visaRequirements),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: _actionColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _JobsMessage extends StatelessWidget {
  const _JobsMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: _actionColor),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}
