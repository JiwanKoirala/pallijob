const maxJobHourlyWage = 1000000;
const jobVisaCodes = ['D-2', 'D-4'];

int? readJobHourlyWage(Object? value) {
  return value is int && value >= 1 && value <= maxJobHourlyWage ? value : null;
}

List<String> readJobVisaRequirements(Object? value) {
  if (value is! List) return const [];
  return List.unmodifiable(jobVisaCodes.where(value.contains));
}
