import 'package:flutter/material.dart';

class RoleAwareStrings {
  const RoleAwareStrings({required this.isEmployer});

  final bool isEmployer;

  String text({required String english, required String korean}) {
    return isEmployer ? korean : english;
  }

  String get studentReferral =>
      text(english: 'Student Referral', korean: '학생 추천');

  String get referJob => text(english: 'Refer a Job', korean: '채용 공고 추천');

  String get manageReferrals =>
      text(english: 'My Referrals', korean: '내 추천 공고');

  String get workplace => text(english: 'Workplace', korean: '근무처');

  String get workingHours => text(english: 'Working hours', korean: '근무 시간');

  String get vacancies => text(english: 'Vacancies', korean: '모집 인원');

  String get employerContact =>
      text(english: 'Employer contact', korean: '고용주 연락처');

  String workType(String value) {
    if (!isEmployer) return value;
    return switch (value) {
      'Part-time' => '시간제',
      'Full-time' => '전일제',
      'Temporary/Contract' => '임시/계약직',
      _ => value,
    };
  }

  String schedule(String value) {
    if (!isEmployer) return value;
    return switch (value) {
      'Weekdays' => '평일',
      'Weekends' => '주말',
      'Flexible' => '유연 근무',
      _ => value,
    };
  }

  String mediumDate(BuildContext context, DateTime date) {
    if (isEmployer) return '${date.year}년 ${date.month}월 ${date.day}일';
    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  String fullDate(BuildContext context, DateTime date) {
    if (isEmployer) return '${date.year}년 ${date.month}월 ${date.day}일';
    return MaterialLocalizations.of(context).formatFullDate(date);
  }

  String timeOfDay(BuildContext context, DateTime date) {
    if (isEmployer) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    return MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(date));
  }
}
