import 'package:flutter/material.dart';
import 'package:pallijob/screens/auth/welcome_screen.dart';
import 'package:pallijob/screens/auth/google_auth_service.dart';
import 'package:pallijob/screens/employer/employer_applications_screen.dart';
import 'package:pallijob/screens/employer/employer_profile_screen.dart';
import 'package:pallijob/screens/employer/manage_jobs_screen.dart';
import 'package:pallijob/screens/employer/post_job_screen.dart';
import 'package:pallijob/screens/notifications/in_app_notification_service.dart';
import 'package:pallijob/screens/notifications/in_app_notifications_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/widgets/pallijob_brand.dart';

import 'employer_messages_screen.dart';
import 'employer_presentation.dart';

class EmployerDashboardScreen extends StatefulWidget {
  const EmployerDashboardScreen({
    super.key,
    this.applicationsService,
    this.notificationsService,
    this.sessionManaged = false,
    this.fullName,
    this.onNameSaved,
  });

  final EmployerApplicationsService? applicationsService;
  final InAppNotificationsService? notificationsService;
  final bool sessionManaged;
  final String? fullName;
  final ValueChanged<String>? onNameSaved;

  @override
  State<EmployerDashboardScreen> createState() =>
      _EmployerDashboardScreenState();
}

class _EmployerDashboardScreenState extends State<EmployerDashboardScreen> {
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

  static const _modules = [
    _DashboardModule(
      action: _DashboardAction.postJob,
      title: '채용 공고 등록',
      description: '새로운 채용 공고를 작성합니다',
      icon: Icons.add_circle_outline_rounded,
    ),
    _DashboardModule(
      action: _DashboardAction.manageJobs,
      title: '채용 공고 관리',
      description: '등록한 채용 공고를 확인하고 수정합니다',
      icon: Icons.work_outline_rounded,
    ),
    _DashboardModule(
      action: _DashboardAction.viewApplications,
      title: '지원서 확인',
      description: '학생들의 지원 내역을 확인합니다',
      icon: Icons.assignment_outlined,
    ),
    _DashboardModule(
      action: _DashboardAction.notifications,
      title: '알림',
      description: '새 지원서와 학생 메시지를 확인합니다',
      icon: Icons.notifications_none_rounded,
    ),
    _DashboardModule(
      action: _DashboardAction.messages,
      title: '메시지',
      description: '학생과 주고받은 메시지를 확인합니다',
      icon: Icons.chat_bubble_outline_rounded,
    ),
    _DashboardModule(
      action: _DashboardAction.myProfile,
      title: '내 프로필',
      description: '고용주 프로필을 관리합니다',
      icon: Icons.person_outline_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: employerAppBar(
        context,
        'PalliJob',
        brand: const PalliJobWordmark(height: 34, maxWidth: 170),
        actions: [
          IconButton(
            tooltip: '로그아웃',
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 360 ? 20.0 : 28.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                20,
                horizontalPadding,
                32,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _EmployerWelcome(
                        fullName: _editedName ?? widget.fullName,
                      ),
                      const SizedBox(height: 16),
                      for (final module in _modules) ...[
                        _ModuleCard(
                          module: module,
                          onTap: switch (module.action) {
                            _DashboardAction.postJob =>
                              () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const PostJobScreen(),
                                ),
                              ),
                            _DashboardAction.manageJobs =>
                              () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const ManageJobsScreen(),
                                ),
                              ),
                            _DashboardAction.viewApplications =>
                              () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => EmployerApplicationsScreen(
                                    applicationsService:
                                        widget.applicationsService,
                                  ),
                                ),
                              ),
                            _DashboardAction.notifications =>
                              () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => InAppNotificationsScreen(
                                    role: InAppNotificationRole.employer,
                                    notificationsService:
                                        widget.notificationsService ??
                                        const FirestoreInAppNotificationsService(),
                                  ),
                                ),
                              ),
                            _DashboardAction.myProfile =>
                              () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => EmployerProfileScreen(
                                    onNameSaved: _onNameSaved,
                                  ),
                                ),
                              ),
                            _DashboardAction.messages =>
                              () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => EmployerMessagesScreen(
                                    applicationsService:
                                        widget.applicationsService ??
                                        const FirestoreEmployerApplicationsService(),
                                  ),
                                ),
                              ),
                          },
                        ),
                        if (module != _modules.last) const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    try {
      await signOutPalliJob();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('로그아웃하지 못했습니다. 다시 시도해 주세요.')),
      );
      return;
    }

    if (!context.mounted || widget.sessionManaged) return;
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }
}

class _EmployerWelcome extends StatelessWidget {
  const _EmployerWelcome({this.fullName});

  final String? fullName;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [OceanBlue.navy, OceanBlue.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: OceanBlue.cardRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.waving_hand_rounded, color: OceanBlue.amber),
            const SizedBox(height: 10),
            Semantics(
              header: true,
              child: Text(
                fullName?.trim().isNotEmpty == true
                    ? '안녕하세요, ${fullName!.trim()}님!'
                    : '고용주님, 환영합니다!',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.headlineSmall?.copyWith(
                  color: OceanBlue.surface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '함께할 인재를 찾아보세요.',
              style: text.bodyMedium?.copyWith(
                color: OceanBlue.surface,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardModule {
  const _DashboardModule({
    required this.action,
    required this.title,
    required this.description,
    required this.icon,
  });

  final _DashboardAction action;
  final String title;
  final String description;
  final IconData icon;
}

enum _DashboardAction {
  postJob,
  manageJobs,
  viewApplications,
  notifications,
  messages,
  myProfile,
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.module, this.onTap});

  final _DashboardModule module;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primaryAction = module.action == _DashboardAction.postJob;
    return Card(
      margin: EdgeInsets.zero,
      color: primaryAction ? OceanBlue.selection : OceanBlue.surface,
      elevation: 0,
      shape: OceanBlue.cardShape,
      child: InkWell(
        onTap: onTap,
        borderRadius: OceanBlue.cardRadius,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: primaryAction
                      ? OceanBlue.primary
                      : OceanBlue.background,
                  borderRadius: OceanBlue.controlRadius,
                ),
                child: Icon(
                  module.icon,
                  color: primaryAction ? OceanBlue.surface : OceanBlue.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      module.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: OceanBlue.navy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      module.description,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: OceanBlue.muted),
                    ),
                    if (onTap == null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '준비 중',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: OceanBlue.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: OceanBlue.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
