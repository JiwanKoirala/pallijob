import 'package:pallijob/l10n/role_aware_strings.dart';
import 'package:pallijob/screens/employer/manage_jobs_screen.dart';
import 'package:pallijob/screens/employer/post_job_screen.dart';
import 'package:flutter/material.dart';
import 'package:pallijob/screens/auth/welcome_screen.dart';
import 'package:pallijob/screens/auth/google_auth_service.dart';
import 'package:pallijob/screens/dashboard/desktop_dashboard_frame.dart';
import 'package:pallijob/screens/notifications/in_app_notification_service.dart';
import 'package:pallijob/screens/notifications/in_app_notifications_screen.dart';
import 'package:pallijob/screens/student/community/community_screen.dart';
import 'package:pallijob/screens/student/community/community_service.dart';
import 'package:pallijob/screens/student/job_posting_terms_summary.dart';
import 'package:pallijob/screens/student/learning/student_learning_screen.dart';
import 'package:pallijob/screens/student/student_applications_screen.dart';
import 'package:pallijob/screens/student/student_interview_prep_screen.dart';
import 'package:pallijob/screens/student/student_job_listings_screen.dart';
import 'package:pallijob/screens/student/student_profile_screen.dart';
import 'package:pallijob/screens/student/student_work_information_screen.dart';

import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/widgets/pallijob_brand.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({
    super.key,
    this.notificationsService,
    this.sessionManaged = false,
    this.fullName,
    this.onNameSaved,
    this.communityService = const FirestoreCommunityService(),
    this.latestJobsStream,
    this.signOut,
  });

  final InAppNotificationsService? notificationsService;
  final bool sessionManaged;
  final String? fullName;
  final ValueChanged<String>? onNameSaved;
  final CommunityService communityService;
  final Stream<List<StudentJobListing>>? latestJobsStream;
  final Future<void> Function()? signOut;

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  String? _editedName;

  void _onNameSaved(String name) {
    if (!mounted) return;
    final updateSession = widget.onNameSaved;
    if (updateSession != null) {
      updateSession(name);
    } else {
      setState(() => _editedName = name);
    }
  }

  static const _previewLimit = 4;
  late final Stream<List<StudentJobListing>> _latestJobs =
      widget.latestJobsStream ?? watchStudentJobs(limit: _previewLimit);

  @override
  Widget build(BuildContext context) {
    final headingStyle = Theme.of(context).textTheme.titleLarge
        ?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w800);
    final actionStyle = IconButton.styleFrom(
      minimumSize: const Size.square(48),
    );

    final width = MediaQuery.sizeOf(context).width;
    final showCommunityLabel =
        width >= 348 && MediaQuery.textScalerOf(context).scale(14) <= 22;

    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: AppBar(
        title: const PalliJobWordmark(height: 34, maxWidth: 170),
        backgroundColor: OceanBlue.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: OceanBlue.navy,
        actions: [
          Tooltip(
            message: 'Community',
            excludeFromSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Semantics(
                label: 'Community',
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: OceanBlue.navy,
                    backgroundColor: OceanBlue.selection,
                    minimumSize: const Size.square(48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: _openCommunity,
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.groups_rounded,
                          color: OceanBlue.primary,
                        ),
                        if (showCommunityLabel) ...[
                          const SizedBox(width: 6),
                          const Text('Community'),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'My Profile',
            style: actionStyle,
            onPressed: () =>
                _open(StudentProfileScreen(onNameSaved: _onNameSaved)),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'Log out',
            style: actionStyle,
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: DesktopDashboardFrame(
          mobileWidth: 528,
          leading: DashboardBrandPanel(
            heading: 'Work & Learn in ',
            accent: 'Korea',
            description:
                'Find part-time opportunities, prepare for work, and '
                'grow your experience in Korea.',
            shortcuts: [
              DashboardShortcut(
                title: 'Jobs',
                description: 'Browse part-time opportunities.',
                icon: Icons.work_rounded,
                onTap: _openListings,
              ),
              DashboardShortcut(
                title: const RoleAwareStrings(isEmployer: false).referJob,
                description: 'Share a job with the employer’s permission.',
                icon: Icons.post_add_rounded,
                onTap: () => _open(
                  const PostJobScreen(isReferral: true, isEmployer: false),
                ),
              ),
              DashboardShortcut(
                title: const RoleAwareStrings(isEmployer: false)
                    .manageReferrals,
                description: 'Manage the jobs you’ve referred.',
                icon: Icons.edit_note_rounded,
                onTap: () => _open(const ManageJobsScreen(referralsOnly: true)),
              ),
              DashboardShortcut(
                title: 'Learning Resources',
                description: 'Get to know Korean workplace culture.',
                icon: Icons.school_rounded,
                onTap: _openLearning,
              ),
            ],
          ),
          trailing: Column(
            children: [
              DashboardShortcut(
                title: 'Community',
                description: 'Connect with fellow international students.',
                icon: Icons.groups_rounded,
                onTap: _openCommunity,
              ),
              DashboardShortcut(
                title: 'Translation',
                description:
                    'Browse job listings and read details in English '
                    'on supported devices.',
                icon: Icons.translate_rounded,
                onTap: _openListings,
              ),
              DashboardShortcut(
                title: 'Work Preparation',
                description: 'Practice interviews for work in Korea.',
                icon: Icons.record_voice_over_rounded,
                onTap: _openInterview,
              ),
              DashboardShortcut(
                title: 'Work & Visa Guide',
                description: 'Understand work authorization requirements.',
                icon: Icons.fact_check_outlined,
                onTap: _openWorkGuide,
              ),
            ],
          ),
          builder: (context, desktop) => LayoutBuilder(
            builder: (context, constraints) {
              final gutter = constraints.maxWidth < 400 ? 16.0 : 24.0;
              final hero = _DashboardHero(
                onSearch: _openListings,
                fullName: _editedName ?? widget.fullName,
              );
              final scrollHero =
                  desktop ||
                  (constraints.maxHeight < 420 &&
                      MediaQuery.textScalerOf(context).scale(14) >= 21);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!scrollHero)
                    Padding(
                      padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 0),
                      child: hero,
                    ),
                  Expanded(
                    child: StreamBuilder<List<StudentJobListing>>(
                      stream: _latestJobs,
                      builder: (context, snapshot) {
                        final jobs =
                            (snapshot.data ?? const <StudentJobListing>[])
                                .where((job) => job.isActive)
                                .toList(growable: false);
                        return ListView(
                          padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 20),
                          children: [
                            if (scrollHero)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: hero,
                              ),
                            Text('Learn & Prepare', style: headingStyle),
                            const SizedBox(height: 8),
                            _LearningEntryCard(
                              title: 'Interview Prep',
                              icon: Icons.record_voice_over_outlined,
                              onTap: _openInterview,
                            ),
                            const SizedBox(height: 8),
                            _LearningEntryCard(
                              title: 'Korean Work Culture',
                              icon: Icons.menu_book_outlined,
                              onTap: _openLearning,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Latest Jobs',
                                    style: headingStyle,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _openListings,
                                  style: TextButton.styleFrom(
                                    foregroundColor: OceanBlue.primary,
                                  ),
                                  child: const Text('See all'),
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
                                    color: OceanBlue.primary,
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
                                      StudentJobDetailsScreen(
                                        job: job,
                                        watchUpdates:
                                            widget.latestJobsStream == null,
                                      ),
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
      bottomNavigationBar: NavigationBar(
        height: 66,
        backgroundColor: OceanBlue.surface,
        indicatorColor: OceanBlue.selection,
        selectedIndex: 0,
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(color: OceanBlue.navy, fontSize: 11, height: 1.1),
        ),
        onDestinationSelected: _openDestination,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.work_outline_rounded),
            selectedIcon: Icon(Icons.work_rounded, color: OceanBlue.primary),
            label: 'Jobs',
          ),
          NavigationDestination(
            icon: const Icon(Icons.assignment_outlined),
            label: width >= 600 ? 'Applications' : 'Apps',
            tooltip: 'My Applications',
          ),
          const NavigationDestination(
            icon: Icon(Icons.notifications_none_rounded),
            label: 'Alerts',
            tooltip: 'Notifications',
          ),
          const NavigationDestination(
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

  void _openCommunity() =>
      _open(CommunityScreen(service: widget.communityService));

  void _openLearning() => _open(const StudentLearningScreen());

  void _openInterview() => _open(const StudentInterviewPrepScreen());

  void _openWorkGuide() => _open(const StudentWorkInformationScreen());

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
        _openWorkGuide();
    }
  }

  Future<void> _signOut() async {
    try {
      await (widget.signOut ?? signOutPalliJob)();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not log out. Please try again.')),
      );
      return;
    }

    if (!mounted || widget.sessionManaged) return;
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({required this.onSearch, this.fullName});

  final String? fullName;

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [OceanBlue.navy, OceanBlue.primary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: OceanBlue.cardRadius,
    ),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.waving_hand_rounded,
                color: OceanBlue.amber,
                size: 23,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  fullName?.trim().isNotEmpty == true
                      ? 'Welcome, ${fullName!.trim()}!'
                      : 'Welcome!',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: OceanBlue.surface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Find your next opportunity in Korea.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: OceanBlue.surface),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: onSearch,
            style: FilledButton.styleFrom(
              backgroundColor: OceanBlue.surface,
              foregroundColor: OceanBlue.navy,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: const RoundedRectangleBorder(
                borderRadius: OceanBlue.controlRadius,
              ),
            ),
            icon: const Icon(Icons.search_rounded),
            label: const Text('Search Jobs'),
          ),
        ],
      ),
    ),
  );
}

class _LearningEntryCard extends StatelessWidget {
  const _LearningEntryCard({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: OceanBlue.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: OceanBlue.cardShape,
      child: ListTile(
        onTap: onTap,
        minTileHeight: 48,
        minLeadingWidth: 24,
        horizontalTitleGap: 10,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: DecoratedBox(
          decoration: const BoxDecoration(
            color: OceanBlue.background,
            borderRadius: OceanBlue.controlRadius,
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: OceanBlue.primary, size: 22),
          ),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w700),
        ),
        trailing: const Icon(
          Icons.arrow_forward_rounded,
          color: OceanBlue.primary,
          size: 18,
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
      color: OceanBlue.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: OceanBlue.cardShape,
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
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: OceanBlue.navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (job.isReferral)
                      Chip(
                        label: Text(
                          const RoleAwareStrings(isEmployer: false)
                              .studentReferral,
                        ),
                      ),
                    const SizedBox(height: 4),
                    DefaultTextStyle.merge(
                      style: textTheme.bodySmall?.copyWith(
                        color: OceanBlue.muted,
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
                      JobHourlyPay(wage: wage, color: OceanBlue.primary),
                    ],
                    if (job.visaRequirements.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      JobVisaChips(
                        codes: job.visaRequirements,
                        backgroundColor: OceanBlue.background,
                        foregroundColor: OceanBlue.navy,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: OceanBlue.primary),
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
          Icon(icon, color: OceanBlue.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}
