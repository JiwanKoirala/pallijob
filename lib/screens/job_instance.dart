import 'package:cloud_firestore/cloud_firestore.dart';

bool matchesJobInstanceIfRecorded(
  Map<String, dynamic> application,
  Map<String, dynamic>? job,
) {
  if (!application.containsKey('jobCreatedAt')) return true;
  final jobCreatedAt = application['jobCreatedAt'];
  return jobCreatedAt is Timestamp && jobCreatedAt == job?['createdAt'];
}

bool matchesRecordedEmployer(
  Map<String, dynamic> application,
  Map<String, dynamic>? job,
) {
  final employer = application.containsKey('verifiedEmployerId')
      ? application['verifiedEmployerId']
      : application['employerId'];
  return employer is String &&
      employer.isNotEmpty &&
      employer == job?['employerId'] &&
      (!application.containsKey('employerId') ||
          application['employerId'] == employer);
}

/// Older listings have no lifecycle field and are active by default.
bool isActiveJob(Map<String, dynamic> job) =>
    (job['jobStatus'] ?? 'active') == 'active';

/// Updates the same posting the user opened, even if its ID has been reused.
Future<void> updateJobInstance(
  String id,
  Timestamp? createdAt,
  Map<String, dynamic> fields,
) async {
  final firestore = FirebaseFirestore.instance;
  final reference = firestore.collection('jobs').doc(id);
  await firestore.runTransaction((transaction) async {
    final snapshot = await transaction.get(reference);
    if (!snapshot.exists || snapshot.data()?['createdAt'] != createdAt) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
    }
    transaction.update(reference, fields);
  });
}
