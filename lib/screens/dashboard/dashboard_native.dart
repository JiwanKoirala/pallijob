import 'package:flutter/widgets.dart';

import '../employer/employer_dashboard_screen.dart';
import '../student/student_dashboard_screen.dart';

Widget buildDashboard({
  required bool isEmployer,
  bool sessionManaged = false,
  VoidCallback? onReady,
}) => isEmployer
    ? EmployerDashboardScreen(sessionManaged: sessionManaged)
    : StudentDashboardScreen(sessionManaged: sessionManaged);
