import 'package:cloud_firestore/cloud_firestore.dart';

bool matchesJobInstanceIfRecorded(
  Map<String, dynamic> application,
  Map<String, dynamic>? job,
) {
  if (!application.containsKey('jobCreatedAt')) return true;
  final jobCreatedAt = application['jobCreatedAt'];
  return jobCreatedAt is Timestamp && jobCreatedAt == job?['createdAt'];
}
