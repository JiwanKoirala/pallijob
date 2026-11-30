import 'dart:async';

import 'package:flutter/material.dart';

import '../../widgets/pallijob_brand.dart';
import '../employer/employer_dashboard_screen.dart' deferred as employer;
import '../student/student_dashboard_screen.dart' deferred as student;

Widget buildDashboard({
  required bool isEmployer,
  bool sessionManaged = false,
  String? fullName,
  ValueChanged<String>? onNameSaved,
  VoidCallback? onReady,
}) => _Dashboard(
  isEmployer: isEmployer,
  sessionManaged: sessionManaged,
  fullName: fullName,
  onNameSaved: onNameSaved,
  onReady: onReady,
);

class _Dashboard extends StatefulWidget {
  const _Dashboard({
    required this.isEmployer,
    required this.sessionManaged,
    this.onReady,
    this.fullName,
    this.onNameSaved,
  });

  final bool isEmployer;
  final bool sessionManaged;
  final String? fullName;
  final ValueChanged<String>? onNameSaved;
  final VoidCallback? onReady;

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  late Future<void> _loading = _load();

  bool _reportedReady = false;

  Future<void> _load() =>
      (widget.isEmployer ? employer.loadLibrary() : student.loadLibrary())
          .timeout(const Duration(seconds: 25));

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _loading,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const PalliJobSplash(message: 'Opening dashboard / 대시보드 열기');
      }
      if (!_reportedReady) {
        _reportedReady = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onReady?.call();
        });
      }
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Could not load the dashboard. Check your connection or reload the page.\n대시보드를 불러오지 못했습니다. 연결을 확인하거나 페이지를 새로고침해 주세요.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () => setState(() => _loading = _load()),
                    child: const Text('Retry / 다시 시도'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return widget.isEmployer
          ? employer.EmployerDashboardScreen(
              sessionManaged: widget.sessionManaged,
              fullName: widget.fullName,
              onNameSaved: widget.onNameSaved,
            )
          : student.StudentDashboardScreen(
              sessionManaged: widget.sessionManaged,
              fullName: widget.fullName,
              onNameSaved: widget.onNameSaved,
            );
    },
  );
}
