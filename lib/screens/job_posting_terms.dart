const maxJobHourlyWage = 1000000;
const jobVisaCodes = ['D-2', 'D-4'];

int? readJobHourlyWage(Object? value) {
  return value is int && value >= 1 && value <= maxJobHourlyWage ? value : null;
}

List<String> readJobVisaRequirements(Object? value) {
  if (value is! List) return const [];
  return List.unmodifiable(jobVisaCodes.where(value.contains));
}

// Match the edge whitespace used by the Firestore rules.
final _employerNameEdgeWhitespace = RegExp(
  r'^[\u0009-\u000d\u0085\uFEFF\p{Z}]+|[\u0009-\u000d\u0085\uFEFF\p{Z}]+$',
  unicode: true,
);

String? readEmployerDisplayName(Object? value) {
  if (value is! String) return null;
  final name = value.replaceAll(_employerNameEdgeWhitespace, '');
  return name.isNotEmpty && name.runes.length <= 100 ? name : null;
}

String? employerDisplayNameFromProfile(Map<String, dynamic> profile) {
  return readEmployerDisplayName(profile['companyName']) ??
      readEmployerDisplayName(profile['businessName']);
}
